package com.votify.backend.services;

import com.votify.backend.models.Rol;
import com.votify.backend.models.dto.RankingDTO;
import com.votify.backend.models.dto.RankingPonderadoDTO;
import com.votify.backend.repositories.VotoRepository;
import com.votify.backend.strategies.RankingBasicoStrategy;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.Mockito;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Arrays;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

@ExtendWith(MockitoExtension.class)
public class VistaAnaliticaAcceptanceTest {

    @Mock
    private VotoRepository votoRepository;

    private RankingBasicoStrategy rankingBasico;

    @BeforeEach
    void setUp() {
        rankingBasico = new RankingBasicoStrategy(votoRepository);
    }

    // PASO 1: Votacion POPULAR → ranking con puntuaciones ordenadas
    @Test
    @DisplayName("Votacion POPULAR muestra ranking ordenado de mayor a menor puntuacion")
    public void ut_votacionPopularMuestraRankingOrdenado() {
        // 1. DADO
        Long idVotacion = 1L;

        RankingDTO r1 = new RankingDTO(10L, "Proyecto Alpha", 9.0);
        RankingDTO r2 = new RankingDTO(20L, "Proyecto Beta", 7.5);
        RankingDTO r3 = new RankingDTO(30L, "Proyecto Gamma", 8.0);

        Mockito.when(votoRepository.obtenerRankingPorRoles(
                Mockito.eq(idVotacion),
                Mockito.eq(Arrays.asList(Rol.PUBLICO, Rol.PARTICIPANTE))))
               .thenReturn(Arrays.asList(r1, r2, r3));

        // 2. CUANDO
        List<RankingPonderadoDTO> ranking = rankingBasico.calcular(idVotacion, "POPULAR");

        // 3. ENTONCES: ordenado de mayor a menor y posiciones asignadas
        assertNotNull(ranking);
        assertEquals(3, ranking.size());
        assertEquals(1, ranking.get(0).getPosicion(), "El primer lugar debe ser posicion 1");
        assertEquals(10L, ranking.get(0).getIdProyecto(), "Proyecto Alpha debe ser primero (9.0 pts)");
        assertTrue(ranking.get(0).getNotaFinalPonderada() >= ranking.get(1).getNotaFinalPonderada(),
            "El ranking debe estar ordenado de mayor a menor puntuacion");
    }

    // PASO 2: Votacion EXPERTA → solo votos del jurado
    @Test
    @DisplayName("Votacion EXPERTA filtra solo los votos del jurado")
    public void ut_votacionExpertaFiltraSoloVotosJurado() {
        // 1. DADO
        Long idVotacion = 2L;

        RankingDTO r1 = new RankingDTO(10L, "Proyecto A", 9.5);
        RankingDTO r2 = new RankingDTO(20L, "Proyecto B", 8.0);

        Mockito.when(votoRepository.obtenerRankingPorRoles(
                Mockito.eq(idVotacion),
                Mockito.eq(Arrays.asList(Rol.JURADO))))
               .thenReturn(Arrays.asList(r1, r2));

        // 2. CUANDO
        List<RankingPonderadoDTO> ranking = rankingBasico.calcular(idVotacion, "EXPERTA");

        // 3. ENTONCES
        assertNotNull(ranking);
        assertEquals(2, ranking.size());
        assertEquals(1, ranking.get(0).getPosicion());
        assertEquals(9.5, ranking.get(0).getNotaFinalPonderada(), 0.01);
    }

    // PASO 3: Posiciones asignadas correctamente 1, 2, 3...
    @Test
    @DisplayName("Las posiciones del ranking deben asignarse correctamente de 1 en adelante")
    public void ut_posicionesAsignadasCorrectamente() {
        // 1. DADO
        Long idVotacion = 3L;

        RankingDTO r1 = new RankingDTO(10L, "Proyecto A", 3.0);
        RankingDTO r2 = new RankingDTO(20L, "Proyecto B", 1.0);
        RankingDTO r3 = new RankingDTO(30L, "Proyecto C", 2.0);

        Mockito.when(votoRepository.obtenerRankingSimplificado(idVotacion))
               .thenReturn(Arrays.asList(r1, r2, r3));

        // 2. CUANDO
        List<RankingPonderadoDTO> ranking = rankingBasico.calcular(idVotacion, null);

        // 3. ENTONCES
        assertNotNull(ranking);
        assertEquals(3, ranking.size());
        assertEquals(1, ranking.get(0).getPosicion());
        assertEquals(2, ranking.get(1).getPosicion());
        assertEquals(3, ranking.get(2).getPosicion());
    }

    // NEGATIVO: Sin votos → lista vacia
    @Test
    @DisplayName("Sin votos el ranking debe estar vacio sin lanzar errores")
    public void ut_sinVotosRankingDebeEstarVacio() {
        // 1. DADO
        Long idVotacion = 4L;

        Mockito.when(votoRepository.obtenerRankingSimplificado(idVotacion))
               .thenReturn(List.of());

        // 2. CUANDO
        List<RankingPonderadoDTO> ranking = rankingBasico.calcular(idVotacion, null);

        // 3. ENTONCES
        assertNotNull(ranking);
        assertTrue(ranking.isEmpty(), "Sin votos el ranking debe estar vacio");
    }
}