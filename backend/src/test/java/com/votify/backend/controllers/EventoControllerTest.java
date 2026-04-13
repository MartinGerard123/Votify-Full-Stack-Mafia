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

    @Autowired
    private EventoService eventoService;

    @Autowired
    private UsuarioRepository usuarioRepository; 

    @Autowired
    private ParticipanteEventoRepository participanteEventoRepository;

    // =========================================================
    // UT10: GESTIÓN BÁSICA DE EVENTOS (Tus tests originales)
    // =========================================================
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

    @Test
    public void deberiaEditarNombreYDescripcion() throws Exception {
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

    @Test
    public void deberiaIgnorarCambioDeReglasSiEstaEnProceso() throws Exception {
        Evento e = new Evento();
        e.setNombre("Evento en Proceso");
        e.setEstado("EN_PROCESO");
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
    }

    @Test
    public void deberiaEliminarFisicamenteSiEstaCreado() throws Exception {
        Evento e = new Evento();
        e.setNombre("A borrar");
        e.setEstado("CREADO");
        e = eventoService.crearEvento(e);

        mockMvc.perform(delete("/api/eventos/" + e.getId()))
               .andExpect(status().isNoContent());
    }

    @Test
    public void deberiaCambiarEstadoACanceladoSiYaComenzo() throws Exception {
        Evento e = new Evento();
        e.setNombre("Evento Marchando");
        e.setEstado("EN_PROCESO");
        e = eventoService.crearEvento(e);

        mockMvc.perform(delete("/api/eventos/" + e.getId()))
               .andExpect(status().isNoContent());
    }

    // ======================================================================================
    // UT20: CONFIGURACIÓN DE PARÁMETROS Y ROLES (El Test Exhaustivo de Integración)
    // ======================================================================================

    /**
     * UT20: "definir las fechas y horas de apertura/cierre de la votación 
     * y establecer las reglas básicas del evento"
     */
    @Test
    public void ut20_deberiaConfigurarParametrosYReglasDelEvento() throws Exception {
        Evento evento = new Evento();
        evento.setNombre("Evento para configurar");
        evento = eventoService.crearEvento(evento);

        String jsonConfig = """
                {
                    "fechaInicioVotacion": "2026-06-01T10:00:00",
                    "fechaFinVotacion": "2026-06-15T20:00:00",
                    "reglasVotacion": "Normativa oficial: 1 persona = 1 voto."
                }
                """;

        mockMvc.perform(put("/api/eventos/" + evento.getId())
               .contentType(MediaType.APPLICATION_JSON)
               .content(jsonConfig))
               .andExpect(status().isOk());
    }

    /**
     * UT20: "gestionar los roles de los usuarios que van a participar"
     */
    @Test
    public void ut20_deberiaAsignarRolJuradoAUsuario() throws Exception {
        jdbcTemplate.execute("DELETE FROM participante_evento");

        Evento evento = new Evento();
        evento.setNombre("Evento UT20 Roles");
        evento = eventoService.crearEvento(evento);

        Usuario usuario = new Usuario();
        usuario.setNombre("Juan Jurado");
        usuario.setEmail("test_jurado_" + System.currentTimeMillis() + "@votify.com");
        usuario.setPassword("123456");
        usuario = usuarioRepository.save(usuario);

        entityManager.flush();
        entityManager.clear();

        String url = String.format("/api/eventos/%d/asignar-rol?idUsuario=%d&rol=%s", 
                                    evento.getId(), usuario.getId(), "JURADO");

        mockMvc.perform(post(url)
               .contentType(MediaType.APPLICATION_JSON))
               .andDo(print()) 
               .andExpect(status().isCreated()); 
    }

    /**
     * UT20: Evitar duplicados en roles.
     */
    @Test
    public void ut20_noDeberiaPermitirDuplicarUsuarioEnMismoEvento() throws Exception {
        Evento evento = new Evento();
        evento.setNombre("Evento Control");
        evento = eventoService.crearEvento(evento);
        
        Usuario usuario = new Usuario();
        usuario.setNombre("Usuario Control");
        usuario.setEmail("dup_" + System.currentTimeMillis() + "@test.com");
        usuario.setPassword("password");
        usuario = usuarioRepository.save(usuario);

        entityManager.flush();

        mockMvc.perform(post("/api/eventos/" + evento.getId() + "/asignar-rol")
               .param("idUsuario", String.valueOf(usuario.getId()))
               .param("rol", "ORGANIZADOR"))
               .andExpect(status().isCreated());
        
        entityManager.flush();

        mockMvc.perform(post("/api/eventos/" + evento.getId() + "/asignar-rol")
               .param("idUsuario", String.valueOf(usuario.getId()))
               .param("rol", "JURADO"))
               .andExpect(status().isBadRequest());
    }
}