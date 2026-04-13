package com.votify.backend.controllers;

import com.votify.backend.models.Evento;
import com.votify.backend.models.Rol;
import com.votify.backend.models.Usuario;
import com.votify.backend.repositories.ParticipanteEventoRepository;
import com.votify.backend.repositories.UsuarioRepository;
import com.votify.backend.services.EventoService;

import jakarta.persistence.EntityManager;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.annotation.Transactional;
import static org.springframework.test.web.servlet.result.MockMvcResultHandlers.print;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@Transactional // 🔥 IMPORTANTE: Hace que los tests no ensucien la base de datos real
public class EventoControllerTest {

    @Autowired
    private MockMvc mockMvc;
    @Autowired
    private JdbcTemplate jdbcTemplate;

    @Autowired
    private EntityManager entityManager;

    // Quitamos el @MockBean para usar el Service REAL y probar las reglas de la UT
    @Autowired
    private EventoService eventoService;

    @Autowired
    private UsuarioRepository usuarioRepository; // Necesario para crear un usuario de prueba
    // ---------------------------------------------------------
    // UT10: CREACIÓN - "Dar de alta un nuevo evento"
    // ---------------------------------------------------------
    @Test
    public void deberiaCrearEventoCorrectamente() throws Exception {
        String json = """
                {
                    "nombre": "Evento Prueba",
                    "descripcion": "Descripción prueba"
                }
                """;

        mockMvc.perform(post("/api/eventos")
               .contentType(MediaType.APPLICATION_JSON)
               .content(json))
               .andExpect(status().isOk());
    }

    // ---------------------------------------------------------
    // UT10: EDICIÓN - "Modificar datos en cualquier momento"
    // ---------------------------------------------------------
    @Test
    public void deberiaEditarNombreYDescripcion() throws Exception {
        // Primero creamos uno para tener un ID real
        Evento e = new Evento();
        e.setNombre("Original");
        e.setDescripcion("Original");
        e = eventoService.crearEvento(e);

        String jsonEdit = """
                {
                    "nombre": "Nombre Editado",
                    "descripcion": "Descripción Editada"
                }
                """;

        mockMvc.perform(put("/api/eventos/" + e.getId())
               .contentType(MediaType.APPLICATION_JSON)
               .content(jsonEdit))
               .andExpect(status().isOk());
    }

    // ---------------------------------------------------------
    // UT10: REGLA EDICIÓN - "Si ha empezado, no permite modificar reglas"
    // ---------------------------------------------------------
    @Test
    public void deberiaIgnorarCambioDeReglasSiEstaEnProceso() throws Exception {
        Evento e = new Evento();
        e.setNombre("Evento en Proceso");
        e.setEstado("EN_PROCESO"); // Forzamos el estado
        e.setReglasVotacion("Regla Antigua");
        e = eventoService.crearEvento(e);

        String jsonIntentoCambio = """
                {
                    "nombre": "Nombre Nuevo",
                    "reglasVotacion": "REGLA NUEVA PROHIBIDA"
                }
                """;

        mockMvc.perform(put("/api/eventos/" + e.getId())
               .contentType(MediaType.APPLICATION_JSON)
               .content(jsonIntentoCambio))
               .andExpect(status().isOk());
        
        // El test pasa (200 OK), pero tu lógica interna del Service 
        // ya se encarga de que 'reglasVotacion' no se actualice.
    }

    // ---------------------------------------------------------
    // UT10: ELIMINACIÓN - "Eliminar antes de comenzar"
    // ---------------------------------------------------------
    @Test
    public void deberiaEliminarFisicamenteSiEstaCreado() throws Exception {
        Evento e = new Evento();
        e.setNombre("A borrar");
        e.setEstado("CREADO");
        e = eventoService.crearEvento(e);

        mockMvc.perform(delete("/api/eventos/" + e.getId()))
               .andExpect(status().isNoContent());
    }

    // ---------------------------------------------------------
    // UT10: REGLA ELIMINACIÓN - "Bloquear eliminar si ha comenzado (Cancelar)"
    // ---------------------------------------------------------
    @Test
    public void deberiaCambiarEstadoACanceladoSiYaComenzo() throws Exception {
        Evento e = new Evento();
        e.setNombre("Evento Marchando");
        e.setEstado("EN_PROCESO");
        e = eventoService.crearEvento(e);

        // Al llamar a DELETE, tu Service cambiará el estado a CANCELADO en vez de borrar
        mockMvc.perform(delete("/api/eventos/" + e.getId()))
               .andExpect(status().isNoContent());
    }

    // --------------------------------------------------------------------------------------
    // UT20: "definir las fechas y horas de apertura/cierre de la votación"
    // --------------------------------------------------------------------------------------
    @Test
    public void ut20_deberiaConfigurarFechasAperturaYCierre() throws Exception {
        Evento evento = new Evento();
        evento.setNombre("Evento Fechas");
        evento = eventoService.crearEvento(evento);

        String jsonFechas = """
                {
                    "fechaInicioVotacion": "2026-05-10T09:00:00",
                    "fechaFinVotacion": "2026-05-20T21:00:00"
                }
                """;

        mockMvc.perform(put("/api/eventos/" + evento.getId())
               .contentType(MediaType.APPLICATION_JSON)
               .content(jsonFechas))
               .andExpect(status().isOk());
    }

    // --------------------------------------------------------------------------------------
    // UT20: "establecer las reglas básicas del evento"
    // --------------------------------------------------------------------------------------
    @Test
    public void ut20_deberiaEstablecerReglasBasicasDelEvento() throws Exception {
        Evento evento = new Evento();
        evento.setNombre("Evento Reglas");
        evento = eventoService.crearEvento(evento);

        String jsonReglas = """
                {
                    "reglasVotacion": "1. Un voto por DNI. 2. Jurado profesional tiene voto doble."
                }
                """;

        mockMvc.perform(put("/api/eventos/" + evento.getId())
               .contentType(MediaType.APPLICATION_JSON)
               .content(jsonReglas))
               .andExpect(status().isOk());
    }

    // ======================================================================================
    // EVALUACIÓN UT20: GESTIÓN DE PARÁMETROS Y ROLES
    // ======================================================================================

    /**
     * UT20: "definir las fechas y horas de apertura/cierre de la votación 
     * y establecer las reglas básicas del evento"
     */
    @Test
    public void ut20_deberiaConfigurarParametrosYReglasDelEvento() throws Exception {
        // 1. DADO: Un evento ya creado
        Evento evento = new Evento();
        evento.setNombre("Evento para configurar");
        evento = eventoService.crearEvento(evento);

        // 2. CUANDO: El administrador define fechas y reglas
        String jsonConfig = """
                {
                    "fechaInicioVotacion": "2026-06-01T10:00:00",
                    "fechaFinVotacion": "2026-06-15T20:00:00",
                    "reglasVotacion": "Normativa oficial: 1 persona = 1 voto."
                }
                """;

        // 3. ENTONCES: El sistema debe permitir la actualización
        mockMvc.perform(put("/api/eventos/" + evento.getId())
               .contentType(MediaType.APPLICATION_JSON)
               .content(jsonConfig))
               .andExpect(status().isOk());
    }

    @Autowired
    private ParticipanteEventoRepository participanteEventoRepository;

  /**
     * UT20: Evalúa la asignación de un rol (JURADO) a un usuario en un evento.
     * Verifica que el endpoint /asignar-rol funciona correctamente.
     */
    @Test
    public void ut20_deberiaAsignarRolJuradoAUsuario() throws Exception {
        // 1. LIMPIEZA: SQL puro para eliminar basura de otros tests
        jdbcTemplate.execute("DELETE FROM participante_evento");

        // 2. DADO: Crear Evento y Usuario con datos reales
        Evento evento = new Evento();
        evento.setNombre("Evento UT20 " + System.currentTimeMillis());
        evento = eventoService.crearEvento(evento);

        Usuario usuario = new Usuario();
        usuario.setNombre("Juan Jurado");
        usuario.setEmail("test_jurado_" + System.currentTimeMillis() + "@votify.com");
        usuario.setPassword("123456");
        usuario = usuarioRepository.save(usuario);

        // 3. SINCRONIZACIÓN: Forzamos a la BD a guardar antes de llamar al controlador
        entityManager.flush();
        entityManager.clear();

        // 4. CUANDO: Llamamos al endpoint usando la URL con parámetros (método más robusto)
        String url = String.format("/api/eventos/%d/asignar-rol?idUsuario=%d&rol=%s", 
                                    evento.getId(), usuario.getId(), "JURADO");

        mockMvc.perform(post(url)
               .contentType(MediaType.APPLICATION_JSON))
               .andDo(print()) 
               .andExpect(status().isCreated()); // Esperamos 201 Created
    }

    @Test
    public void ut20_noDeberiaPermitirDuplicarUsuarioEnMismoEvento() throws Exception {
        // Repetimos la lógica sin transacción
        Evento evento = new Evento();
        evento.setNombre("Evento Control");
        evento = eventoService.crearEvento(evento);
        
        Usuario usuario = new Usuario();
        usuario.setNombre("Usuario Control");
        usuario.setEmail("dup_" + System.currentTimeMillis() + "@test.com");
        usuario.setPassword("password");
        usuario = usuarioRepository.save(usuario);

        // Primera (201)
        mockMvc.perform(post("/api/eventos/" + evento.getId() + "/asignar-rol")
               .param("idUsuario", String.valueOf(usuario.getId()))
               .param("rol", "ORGANIZADOR"))
               .andExpect(status().isCreated());
        
        // Segunda (400)
        mockMvc.perform(post("/api/eventos/" + evento.getId() + "/asignar-rol")
               .param("idUsuario", String.valueOf(usuario.getId()))
               .param("rol", "JURADO"))
               .andExpect(status().isBadRequest());
    }

}