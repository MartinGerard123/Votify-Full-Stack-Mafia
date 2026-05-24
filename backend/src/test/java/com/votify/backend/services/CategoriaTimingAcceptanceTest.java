package com.votify.backend.services;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import com.votify.backend.factories.VotoFactory;
import com.votify.backend.models.Votacion;
import com.votify.backend.models.Voto;
import com.votify.backend.repositories.CriterioRepository;
import com.votify.backend.repositories.DetalleVotoMulticriterioRepository;
import com.votify.backend.repositories.DetalleVotoRepository;
import com.votify.backend.repositories.ProyectoRepository;
import com.votify.backend.repositories.UsuarioRepository;
import com.votify.backend.repositories.VotacionCriterioRepository;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.repositories.VotoRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.Optional;

@ExtendWith(MockitoExtension.class)
public class CategoriaTimingAcceptanceTest {

    @Mock private VotacionRepository votacionRepository;
    @Mock private VotoRepository votoRepository;
    @Mock private DetalleVotoRepository detalleVotoRepository;
    @Mock private DetalleVotoMulticriterioRepository detalleVotoMulticriterioRepository;
    @Mock private VotoFactory votoFactory;
    @Mock private UsuarioRepository usuarioRepository;
    @Mock private ProyectoRepository proyectoRepository;
    @Mock private CriterioRepository criterioRepository;
    @Mock private VotacionCriterioRepository votacionCriterioRepository;

    @InjectMocks private VotoService votoService;

    // PASO 1: Tiempos dispares asignados a dos categorías sin conflicto entre ellas
    @Test
    void escenario1_DosCategoriasConTiemposDisparesNoTienenConflicto() {
        LocalDateTime ahora = LocalDateTime.now(ZoneOffset.UTC);

        Votacion categoriaA = new Votacion();
        categoriaA.setId(1L);
        categoriaA.setInicio(ahora);
        categoriaA.setFin(ahora.plusMinutes(30));
        categoriaA.setEstado("CREADO");

        Votacion categoriaB = new Votacion();
        categoriaB.setId(2L);
        categoriaB.setInicio(ahora);
        categoriaB.setFin(ahora.plusHours(24));
        categoriaB.setEstado("CREADO");

        assertNotEquals(categoriaA.getFin(), categoriaB.getFin(),
                "Cada categoría debe tener su propio tiempo de cierre");
        assertEquals("ABIERTA", categoriaA.calcularEstadoReal());
        assertEquals("ABIERTA", categoriaB.calcularEstadoReal());
    }

    // PASO 2 (a): Dashboard refleja ABIERTA cuando now está entre inicio y fin
    @Test
    void escenario2a_EstadoAbiertaCuandoVotacionEnCurso() {
        Votacion votacion = new Votacion();
        votacion.setInicio(LocalDateTime.now(ZoneOffset.UTC).minusMinutes(5));
        votacion.setFin(LocalDateTime.now(ZoneOffset.UTC).plusMinutes(25));
        votacion.setEstado("CREADO");

        assertEquals("ABIERTA", votacion.calcularEstadoReal());
    }

    // PASO 2 (b): Dashboard refleja PROGRAMADA cuando now es anterior al inicio
    @Test
    void escenario2b_EstadoProgramadaCuandoVotacionNoHaEmpezado() {
        Votacion votacion = new Votacion();
        votacion.setInicio(LocalDateTime.now(ZoneOffset.UTC).plusHours(1));
        votacion.setFin(LocalDateTime.now(ZoneOffset.UTC).plusHours(25));
        votacion.setEstado("CREADO");

        assertEquals("PROGRAMADA", votacion.calcularEstadoReal());
    }

    // PASO 2 (c): Dashboard refleja CERRADA cuando now supera el fin
    @Test
    void escenario2c_EstadoCerradaCuandoVotacionHaExpirado() {
        Votacion votacion = new Votacion();
        votacion.setInicio(LocalDateTime.now(ZoneOffset.UTC).minusHours(2));
        votacion.setFin(LocalDateTime.now(ZoneOffset.UTC).minusMinutes(1));
        votacion.setEstado("CREADO");

        assertEquals("CERRADA", votacion.calcularEstadoReal());
    }

    // PASO 3: El cierre manual del organizador prevalece sobre el temporizador automático
    @Test
    void escenario3_CierreManualPrevaleceSObreTimer() {
        Votacion votacion = new Votacion();
        votacion.setInicio(LocalDateTime.now(ZoneOffset.UTC).minusMinutes(10));
        votacion.setFin(LocalDateTime.now(ZoneOffset.UTC).plusMinutes(50)); // aún en tiempo
        votacion.setEstado("CERRADA"); // pero el organizador la forzó a cerrada

        assertEquals("CERRADA", votacion.calcularEstadoReal(),
                "El cierre manual debe prevalecer sobre el temporizador automático");
    }

    // PASO 4 (a): La API bloquea el voto en una categoría cerrada manualmente
    @Test
    void escenario4a_VotoBloqueadoEnCategoriaCerradaManualmente() {
        Votacion votacion = new Votacion();
        votacion.setId(1L);
        votacion.setInicio(LocalDateTime.now(ZoneOffset.UTC).minusMinutes(10));
        votacion.setFin(LocalDateTime.now(ZoneOffset.UTC).plusMinutes(50));
        votacion.setEstado("CERRADA");
        votacion.setPermiteAutovoto(true);

        when(votacionRepository.findById(1L)).thenReturn(Optional.of(votacion));

        RuntimeException ex = assertThrows(RuntimeException.class, () ->
                votoService.emitirVoto(99L, 1L, 200L, 99L, 8.0, "Buen proyecto"));

        assertTrue(ex.getMessage().toLowerCase().contains("cerrada"),
                "El error debe indicar que la votación está cerrada");
    }

    // PASO 4 (b): La API bloquea el voto en una categoría que aún no ha empezado
    @Test
    void escenario4b_VotoBloqueadoEnCategoriaNoIniciada() {
        Votacion votacion = new Votacion();
        votacion.setId(2L);
        votacion.setInicio(LocalDateTime.now(ZoneOffset.UTC).plusHours(2));
        votacion.setFin(LocalDateTime.now(ZoneOffset.UTC).plusHours(26));
        votacion.setEstado("CREADO");
        votacion.setPermiteAutovoto(true);

        when(votacionRepository.findById(2L)).thenReturn(Optional.of(votacion));

        RuntimeException ex = assertThrows(RuntimeException.class, () ->
                votoService.emitirVoto(99L, 2L, 200L, 99L, 8.0, "Buen proyecto"));

        assertTrue(ex.getMessage().toLowerCase().contains("comenzado"),
                "El error debe indicar que la votación aún no ha comenzado");
    }
}
