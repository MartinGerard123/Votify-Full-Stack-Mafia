package com.votify.backend.services;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import com.votify.backend.factories.VotoFactory;
import com.votify.backend.models.Usuario;
import com.votify.backend.models.Votacion;
import com.votify.backend.models.Voto;
import com.votify.backend.models.dto.NotaCriterioDTO;
import com.votify.backend.models.dto.VotoMulticriterioRequestDTO;
import com.votify.backend.repositories.CriterioRepository;
import com.votify.backend.repositories.DetalleVotoMulticriterioRepository;
import com.votify.backend.repositories.DetalleVotoRepository;
import com.votify.backend.repositories.ProyectoRepository;
import com.votify.backend.repositories.UsuarioRepository;
import com.votify.backend.repositories.VotacionCriterioRepository;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.repositories.VotoCriterioDetalleRepository;
import com.votify.backend.repositories.VotoRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.ZoneOffset;
import java.util.List;
import java.util.Optional;

/**
 * UT-140 — Control de voto duplicado por categoría
 *
 * Criterio de aceptación: un usuario que ya ha participado no puede volver
 * a votar en la misma votación (categoría). El backend debe rechazar la
 * solicitud sin registrar ningún dato adicional.
 *
 * Requisito no funcional: la consulta de validación debe resolverse con
 * latencia mínima (umbral aceptable: < 200 ms en entorno de pruebas con mock).
 */
@ExtendWith(MockitoExtension.class)
public class VotoDuplicadoAcceptanceTest {

    // ── Repositorios mockeados ──────────────────────────────────────────────
    @Mock private VotoRepository votoRepository;
    @Mock private DetalleVotoRepository detalleVotoRepository;
    @Mock private DetalleVotoMulticriterioRepository detalleVotoMulticriterioRepository;
    @Mock private VotacionRepository votacionRepository;
    @Mock private UsuarioRepository usuarioRepository;
    @Mock private ProyectoRepository proyectoRepository;
    @Mock private CriterioRepository criterioRepository;
    @Mock private VotacionCriterioRepository votacionCriterioRepository;
    @Mock private VotoCriterioDetalleRepository votoCriterioDetalleRepository;

    private VotoService votoService;

    // ── Constantes de escenario ─────────────────────────────────────────────
    private static final Long ID_USUARIO  = 1L;
    private static final Long ID_VOTACION = 100L;
    private static final Long ID_PROYECTO = 10L;

    @BeforeEach
    void setUp() {
        VotoFactory votoFactory = new VotoFactory();
        votoService = new VotoService(
            votoRepository,
            detalleVotoRepository,
            detalleVotoMulticriterioRepository,
            votoFactory,
            votacionRepository,
            usuarioRepository,
            proyectoRepository,
            criterioRepository,
            votacionCriterioRepository,
            votoCriterioDetalleRepository,
            new com.votify.backend.strategies.ValidacionEstandar(),
            new com.votify.backend.strategies.ValidacionReparto(votoRepository),
            new com.votify.backend.strategies.ValidacionRanking()
        );
    }

    // ────────────────────────────────────────────────────────────────────────
    // ESCENARIO 1 — Intento de voto duplicado (vía emitirVoto)
    //
    // CONDICIONES : Usuario autenticado. Su ID ya figura en BD como votante
    //               del mismo proyecto en la misma votación (categoría).
    // PASOS       : Enviar petición a la API para emitir un nuevo voto.
    // RESULTADO   : El backend lanza excepción y no registra el voto.
    // ────────────────────────────────────────────────────────────────────────
    @Test
    void escenario1_UsuarioYaVoto_cuandoIntentaVotarDeNuevo_entoncesBackendRechaza() {
        // ARRANGE — la votación existe y está activa
        Votacion votacion = votacionActiva();
        when(votacionRepository.findById(ID_VOTACION)).thenReturn(Optional.of(votacion));

        // El usuario ya tiene un voto registrado para este proyecto en esta votación
        Voto votoExistente = new Voto();
        votoExistente.setId(999L);
        votoExistente.setIdUsuario(ID_USUARIO);
        votoExistente.setIdVotacion(ID_VOTACION);
        votoExistente.setIdProyecto(ID_PROYECTO);
        when(votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(ID_USUARIO, ID_PROYECTO, ID_VOTACION))
                .thenReturn(Optional.of(votoExistente));

        Usuario usuario = new Usuario();
        usuario.setId(ID_USUARIO);
        when(usuarioRepository.findById(ID_USUARIO)).thenReturn(Optional.of(usuario));

        // ACT & ASSERT
        RuntimeException excepcion = assertThrows(RuntimeException.class, () ->
            votoService.emitirVoto(ID_USUARIO, ID_VOTACION, ID_PROYECTO, null, 8.0, "Segundo intento"),
            "El backend debe rechazar un segundo voto del mismo usuario en la misma votación"
        );

        assertTrue(excepcion.getMessage().contains("enviado"),
            "El mensaje de error debe indicar que ya se ha enviado una evaluacion");

        // ASSERT — ningún voto nuevo se guarda en la base de datos
        verify(votoRepository, never()).save(any(Voto.class));
        verify(detalleVotoRepository, never()).save(any());
    }

    // ────────────────────────────────────────────────────────────────────────
    // ESCENARIO 2 — Primer voto del usuario (caso positivo de referencia)
    //
    // CONDICIONES : Usuario autenticado sin votos previos en esa votación.
    // PASOS       : Enviar petición para emitir un voto.
    // RESULTADO   : El backend acepta y persiste el voto correctamente.
    // ────────────────────────────────────────────────────────────────────────
    @Test
    void escenario2_UsuarioSinVotosPrevios_cuandoVota_entoncesBackendAcepta() {
        // ARRANGE
        Votacion votacion = votacionActiva();
        when(votacionRepository.findById(ID_VOTACION)).thenReturn(Optional.of(votacion));

        // No existe voto previo para este usuario + proyecto + votación
        when(votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(ID_USUARIO, ID_PROYECTO, ID_VOTACION))
                .thenReturn(Optional.empty());

        Usuario usuario = new Usuario();
        usuario.setId(ID_USUARIO);
        when(usuarioRepository.findById(ID_USUARIO)).thenReturn(Optional.of(usuario));

        Voto votoGuardado = new Voto();
        votoGuardado.setId(1L);
        when(votoRepository.save(any(Voto.class))).thenReturn(votoGuardado);

        // ACT & ASSERT
        assertDoesNotThrow(() ->
            votoService.emitirVoto(ID_USUARIO, ID_VOTACION, ID_PROYECTO, null, 8.0, "Gran proyecto"),
            "El primer voto de un usuario debe ser aceptado sin errores"
        );

        verify(votoRepository, times(1)).save(any(Voto.class));
        verify(detalleVotoRepository, times(1)).save(any());
    }

    // ────────────────────────────────────────────────────────────────────────
    // ESCENARIO 3 — Voto duplicado en modo multicriterio
    //
    // CONDICIONES : Usuario autenticado. Voto previo ya registrado para esa
    //               votación multicriterio (categoría con criterios ponderados).
    // PASOS       : Enviar petición multicriterio para el mismo proyecto.
    // RESULTADO   : El backend lanza excepción y no guarda ningún detalle.
    // ────────────────────────────────────────────────────────────────────────
    @Test
    void escenario3_UsuarioYaVotoMulticriterio_cuandoReintenta_entoncesBackendRechaza() {
        // ARRANGE
        Votacion votacion = votacionActiva();
        when(votacionRepository.findById(ID_VOTACION)).thenReturn(Optional.of(votacion));

        // Voto anterior ya registrado
        Voto votoExistente = new Voto();
        votoExistente.setId(888L);
        when(votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(ID_USUARIO, ID_PROYECTO, ID_VOTACION))
                .thenReturn(Optional.of(votoExistente));

        VotoMulticriterioRequestDTO dto = new VotoMulticriterioRequestDTO();
        dto.setIdUsuario(ID_USUARIO);
        dto.setIdVotacion(ID_VOTACION);
        dto.setIdProyecto(ID_PROYECTO);
        dto.setComentario("Reintento multicriterio");
        NotaCriterioDTO nota = new NotaCriterioDTO();
        nota.setIdCriterio(1L);
        nota.setNota(9.0);
        dto.setNotas(List.of(nota));

        // ACT & ASSERT
        RuntimeException excepcion = assertThrows(RuntimeException.class, () ->
            votoService.emitirVotoMulticriterio(dto),
            "El voto multicriterio duplicado debe ser rechazado"
        );

        assertTrue(excepcion.getMessage().contains("evaluado"),
            "El mensaje debe indicar que el proyecto ya fue evaluado en esta votacion");

        verify(votoRepository, never()).save(any(Voto.class));
        verify(detalleVotoMulticriterioRepository, never()).save(any());
    }

    // ────────────────────────────────────────────────────────────────────────
    // ESCENARIO 4 — Rendimiento: la validación de duplicado es inmediata
    //
    // CONDICIONES : Usuario autenticado con voto previo registrado.
    // PASOS       : Medir el tiempo total que tarda el servicio en rechazar.
    // RESULTADO   : El rechazo ocurre en menos de 200 ms (umbral con mocks).
    //               (Requisito no funcional: latencia mínima en la consulta
    //               de validación para no penalizar la experiencia de usuario.)
    // ────────────────────────────────────────────────────────────────────────
    @Test
    void escenario4_ValidacionDeDuplicadoEsInmediata_rendimientoAceptable() {
        // ARRANGE
        Votacion votacion = votacionActiva();
        when(votacionRepository.findById(ID_VOTACION)).thenReturn(Optional.of(votacion));

        Voto votoExistente = new Voto();
        votoExistente.setId(777L);
        when(votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(ID_USUARIO, ID_PROYECTO, ID_VOTACION))
                .thenReturn(Optional.of(votoExistente));

        Usuario usuario = new Usuario();
        usuario.setId(ID_USUARIO);
        when(usuarioRepository.findById(ID_USUARIO)).thenReturn(Optional.of(usuario));

        // ACT — medir tiempo de la validación
        long inicio = System.currentTimeMillis();
        assertThrows(RuntimeException.class, () ->
            votoService.emitirVoto(ID_USUARIO, ID_VOTACION, ID_PROYECTO, null, 7.0, "Test rendimiento")
        );
        long duracion = System.currentTimeMillis() - inicio;

        // ASSERT — la validación no debe penalizar la experiencia de usuario
        assertTrue(duracion < 200,
            "La validación de duplicado debe completarse en menos de 200 ms, tardó: " + duracion + " ms");
    }

    // ────────────────────────────────────────────────────────────────────────
    // ESCENARIO 5 — Integridad: dos usuarios distintos pueden votar el mismo
    //               proyecto en la misma votación (no se bloquean entre sí)
    //
    // CONDICIONES : Usuario A ya votó. Usuario B aún no ha votado.
    // PASOS       : Usuario B intenta votar el mismo proyecto.
    // RESULTADO   : El voto de B se acepta; el de A no se duplica.
    // ────────────────────────────────────────────────────────────────────────
    @Test
    void escenario5_UsuarioDistintoNoBloqueado_cuandoOtroUsuarioYaVoto() {
        Long idUsuarioB = 2L;

        // ARRANGE
        Votacion votacion = votacionActiva();
        when(votacionRepository.findById(ID_VOTACION)).thenReturn(Optional.of(votacion));

        // Usuario A ya votó en sesión anterior; Usuario B no ha votado aún.
        // Solo se stubea B porque el test únicamente invoca emitirVoto con idUsuarioB.
        when(votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(idUsuarioB, ID_PROYECTO, ID_VOTACION))
                .thenReturn(Optional.empty());

        Usuario usuarioB = new Usuario();
        usuarioB.setId(idUsuarioB);
        when(usuarioRepository.findById(idUsuarioB)).thenReturn(Optional.of(usuarioB));

        Voto votoGuardado = new Voto();
        votoGuardado.setId(2L);
        when(votoRepository.save(any(Voto.class))).thenReturn(votoGuardado);

        // ACT & ASSERT — B puede votar sin problema
        assertDoesNotThrow(() ->
            votoService.emitirVoto(idUsuarioB, ID_VOTACION, ID_PROYECTO, null, 9.0, "Voto usuario B"),
            "Un usuario diferente no debe verse bloqueado por el voto de otro"
        );

        // El voto de B se persiste; el de A ya estaba, no se guarda de nuevo
        verify(votoRepository, times(1)).save(any(Voto.class));
    }

    // ── Helper ─────────────────────────────────────────────────────────────

    private Votacion votacionActiva() {
        Votacion votacion = new Votacion();
        votacion.setId(ID_VOTACION);
        votacion.setPermiteAutovoto(true);
        // El servicio usa ZoneOffset.UTC en calcularEstadoReal(); usamos la misma zona aquí.
        votacion.setInicio(java.time.LocalDateTime.now(ZoneOffset.UTC).minusHours(1));
        votacion.setFin(java.time.LocalDateTime.now(ZoneOffset.UTC).plusHours(1));
        return votacion;
    }
}
