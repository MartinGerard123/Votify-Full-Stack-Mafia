package com.votify.backend.services;

import com.votify.backend.models.Votacion;
import com.votify.backend.models.dto.RankingDTO;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.repositories.VotoRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.Mockito;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;

@ExtendWith(MockitoExtension.class)
public class ProgresoVotacionAcceptanceTest {

    @Mock
    private VotoRepository votoRepository;

    @Mock
    private VotacionRepository votacionRepository;

    @Mock
    private RankingPonderadoService rankingPonderadoService;

    private RankingService rankingService;

    @BeforeEach
    void setUp() {
        rankingService = new RankingService();
        // Inyectar mocks manualmente via reflection
        try {
            var f1 = RankingService.class.getDeclaredField("votoRepository");
            f1.setAccessible(true);
            f1.set(rankingService, votoRepository);

            var f2 = RankingService.class.getDeclaredField("votacionRepository");
            f2.setAccessible(true);
            f2.set(rankingService, votacionRepository);

            var f3 = RankingService.class.getDeclaredField("rankingPonderadoService");
            f3.setAccessible(true);
            f3.set(rankingService, rankingPonderadoService);
        } catch (Exception e) {
            throw new RuntimeException("Error inyectando mocks", e);
        }
    }

    // PASO 1: El sistema muestra correctamente el ranking actual
    @Test
    @DisplayName("El sistema muestra correctamente el ranking de proyectos con votos")
    public void ut_sistemaDebeContarVotosEmitidosCorrectamente() {
        // 1. DADO
        Long idVotacion = 1L;

        Votacion votacion = new Votacion();
        votacion.setTipoMecanica(com.votify.backend.models.TipoMecanica.REPARTO);

        RankingDTO r1 = new RankingDTO(10L, "Proyecto A", 8.0);
        RankingDTO r2 = new RankingDTO(20L, "Proyecto B", 6.0);

        Mockito.when(votacionRepository.findById(idVotacion))
               .thenReturn(Optional.of(votacion));
        Mockito.when(votoRepository.obtenerRankingSimplificado(idVotacion))
               .thenReturn(Arrays.asList(r1, r2));

        // 2. CUANDO
        List<RankingDTO> ranking = rankingService.calcularRanking(idVotacion, null);

        // 3. ENTONCES
        assertNotNull(ranking);
        assertEquals(2, ranking.size(),
            "Deben contarse todos los proyectos con votos");
    }

    // PASO 2: El ranking debe estar ordenado correctamente
    @Test
    @DisplayName("El ranking actual debe estar ordenado de mayor a menor puntuacion")
    public void ut_rankingActualDebeEstarOrdenadoCorrectamente() {
        // 1. DADO
        Long idVotacion = 1L;

        Votacion votacion = new Votacion();
        votacion.setTipoMecanica(com.votify.backend.models.TipoMecanica.REPARTO);

        RankingDTO r1 = new RankingDTO(10L, "Proyecto A", 9.5);
        RankingDTO r2 = new RankingDTO(20L, "Proyecto B", 7.0);

        Mockito.when(votacionRepository.findById(idVotacion))
               .thenReturn(Optional.of(votacion));
        Mockito.when(votoRepository.obtenerRankingSimplificado(idVotacion))
               .thenReturn(Arrays.asList(r1, r2));

        // 2. CUANDO
        List<RankingDTO> ranking = rankingService.calcularRanking(idVotacion, null);

        // 3. ENTONCES
        assertNotNull(ranking);
        assertEquals(2, ranking.size());
        assertEquals(10L, ranking.get(0).getIdProyecto(),
            "El proyecto con mayor puntuacion debe ir primero");
    }

    // PASO 3: El sistema calcula correctamente el estado ACTIVA
    @Test
    @DisplayName("El sistema debe indicar correctamente si la votacion sigue activa")
    public void ut_sistemaDebeIndicarSiVotacionSigueActiva() {
        // 1. DADO
        Votacion votacion = new Votacion();
        votacion.setInicio(LocalDateTime.now().minusHours(1));
        votacion.setFin(LocalDateTime.now().plusHours(2));

        // 2. CUANDO
        String estadoReal = votacion.calcularEstadoReal();

        // 3. ENTONCES
        assertEquals("ACTIVA", estadoReal,
            "La votacion debe estar ACTIVA si la fecha actual esta entre inicio y fin");
    }

    // NEGATIVO: Sin votos → lista vacia sin errores
    @Test
    @DisplayName("Una votacion sin votos debe devolver lista vacia sin lanzar errores")
    public void ut_votacionSinVotosDebeRetornarListaVacia() {
        // 1. DADO
        Long idVotacion = 3L;

        Votacion votacion = new Votacion();
        votacion.setTipoMecanica(com.votify.backend.models.TipoMecanica.REPARTO);

        Mockito.when(votacionRepository.findById(idVotacion))
               .thenReturn(Optional.of(votacion));
        Mockito.when(votoRepository.obtenerRankingSimplificado(idVotacion))
               .thenReturn(List.of());

        // 2. CUANDO
        List<RankingDTO> ranking = rankingService.calcularRanking(idVotacion, null);

        // 3. ENTONCES
        assertNotNull(ranking, "La lista no debe ser null aunque no haya votos");
        assertTrue(ranking.isEmpty(),
            "La lista debe estar vacia si no hay votos registrados");
    }

    // NEGATIVO: Votacion finalizada no debe estar ACTIVA
    @Test
    @DisplayName("Una votacion finalizada no debe aparecer como ACTIVA")
    public void ut_votacionFinalizadaNoDebeEstarActiva() {
        // 1. DADO
        Votacion votacion = new Votacion();
        votacion.setEstado("FINALIZADA");
        votacion.setFin(LocalDateTime.now().minusHours(1));

        // 2. CUANDO
        String estadoReal = votacion.calcularEstadoReal();

        // 3. ENTONCES
        assertEquals("FINALIZADA", estadoReal,
            "Una votacion marcada como FINALIZADA debe mantener ese estado");
        assertNotEquals("ACTIVA", estadoReal,
            "Una votacion finalizada NO debe aparecer como ACTIVA");
    }
}