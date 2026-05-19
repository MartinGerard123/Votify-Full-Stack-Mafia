package com.votify.backend.services;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.Mockito.*;

import com.votify.backend.models.TipoMecanica;
import com.votify.backend.models.Votacion;
import com.votify.backend.models.dto.RankingPonderadoDTO;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.strategies.EstrategiaRankingPonderado;
import com.votify.backend.strategies.RankingBasicoStrategy;
import com.votify.backend.strategies.RankingMulticriterioStrategy;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;
import java.util.Optional;

@ExtendWith(MockitoExtension.class)
public class RankingPonderadoServiceStrategyTest {

    @Mock
    private VotacionRepository votacionRepository;

    @Mock
    private RankingBasicoStrategy rankingBasico;

    @Mock
    private RankingMulticriterioStrategy rankingMulticriterio;

    @Mock
    private Votacion votacion;

    private RankingPonderadoService rankingService;

    @BeforeEach
    void setUp() {
        rankingService = new RankingPonderadoService(
            votacionRepository,
            rankingBasico,
            rankingMulticriterio
        );
    }

    @Test
    void dadoTipoMecanicaEstandar_cuandoCalcularRanking_entoncesUsaRankingBasico() {
        // ARRANGE
        Long idVotacion = 1L;
        when(votacionRepository.findById(idVotacion)).thenReturn(Optional.of(votacion));
        when(votacion.getTipoMecanica()).thenReturn(TipoMecanica.ESTANDAR);

        List<RankingPonderadoDTO> expectedRanking = List.of(
            new RankingPonderadoDTO(1L, "Proyecto 1", 8.5, 1)
        );
        when(rankingBasico.calcular(idVotacion, null)).thenReturn(expectedRanking);

        // ACT
        List<RankingPonderadoDTO> result = rankingService.calcularRankingPonderado(idVotacion, null);

        // ASSERT
        assertEquals(expectedRanking, result);
        verify(rankingBasico).calcular(idVotacion, null);
        verify(rankingMulticriterio, never()).calcular(anyLong(), any());
    }

    @Test
    void dadoTipoMecanicaReparto_cuandoCalcularRanking_entoncesUsaRankingBasico() {
        // ARRANGE
        Long idVotacion = 1L;
        when(votacionRepository.findById(idVotacion)).thenReturn(Optional.of(votacion));
        when(votacion.getTipoMecanica()).thenReturn(TipoMecanica.REPARTO);

        List<RankingPonderadoDTO> expectedRanking = List.of(
            new RankingPonderadoDTO(1L, "Proyecto 1", 7.0, 1)
        );
        when(rankingBasico.calcular(idVotacion, null)).thenReturn(expectedRanking);

        // ACT
        List<RankingPonderadoDTO> result = rankingService.calcularRankingPonderado(idVotacion, null);

        // ASSERT
        assertEquals(expectedRanking, result);
        verify(rankingBasico).calcular(idVotacion, null);
        verify(rankingMulticriterio, never()).calcular(anyLong(), any());
    }

    @Test
    void dadoTipoMecanicaRanking_cuandoCalcularRanking_entoncesUsaRankingBasico() {
        // ARRANGE
        Long idVotacion = 1L;
        when(votacionRepository.findById(idVotacion)).thenReturn(Optional.of(votacion));
        when(votacion.getTipoMecanica()).thenReturn(TipoMecanica.RANKING);

        List<RankingPonderadoDTO> expectedRanking = List.of(
            new RankingPonderadoDTO(1L, "Proyecto 1", 9.0, 1)
        );
        when(rankingBasico.calcular(idVotacion, null)).thenReturn(expectedRanking);

        // ACT
        List<RankingPonderadoDTO> result = rankingService.calcularRankingPonderado(idVotacion, null);

        // ASSERT
        assertEquals(expectedRanking, result);
        verify(rankingBasico).calcular(idVotacion, null);
        verify(rankingMulticriterio, never()).calcular(anyLong(), any());
    }

    @Test
    void dadoTipoMecanicaMulticriterio_cuandoCalcularRanking_entoncesUsaRankingMulticriterio() {
        // ARRANGE
        Long idVotacion = 1L;
        when(votacionRepository.findById(idVotacion)).thenReturn(Optional.of(votacion));
        when(votacion.getTipoMecanica()).thenReturn(TipoMecanica.MULTICRITERIO);

        RankingPonderadoDTO dto = new RankingPonderadoDTO(1L, "Proyecto 1", 8.2, 1);
        dto.setDesglose(List.of());
        List<RankingPonderadoDTO> expectedRanking = List.of(dto);
        when(rankingMulticriterio.calcular(idVotacion, null)).thenReturn(expectedRanking);

        // ACT
        List<RankingPonderadoDTO> result = rankingService.calcularRankingPonderado(idVotacion, null);

        // ASSERT
        assertEquals(expectedRanking, result);
        verify(rankingMulticriterio).calcular(idVotacion, null);
        verify(rankingBasico, never()).calcular(anyLong(), any());
    }

    @Test
    void dadoTipoMecanicaDesconocido_cuandoCalcularRanking_entoncesUsaRankingBasicoPorDefecto() {
        // ARRANGE
        Long idVotacion = 1L;
        when(votacionRepository.findById(idVotacion)).thenReturn(Optional.of(votacion));
        when(votacion.getTipoMecanica()).thenReturn(null); // Tipo desconocido

        List<RankingPonderadoDTO> expectedRanking = List.of(
            new RankingPonderadoDTO(1L, "Proyecto 1", 6.0, 1)
        );
        when(rankingBasico.calcular(idVotacion, null)).thenReturn(expectedRanking);

        // ACT
        List<RankingPonderadoDTO> result = rankingService.calcularRankingPonderado(idVotacion, null);

        // ASSERT
        assertEquals(expectedRanking, result);
        verify(rankingBasico).calcular(idVotacion, null);
        verify(rankingMulticriterio, never()).calcular(anyLong(), any());
    }
}