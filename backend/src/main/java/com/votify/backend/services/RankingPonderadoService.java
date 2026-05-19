package com.votify.backend.services;

import com.votify.backend.models.TipoMecanica;
import com.votify.backend.models.Votacion;
import com.votify.backend.models.dto.RankingPonderadoDTO;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.strategies.EstrategiaRankingPonderado;
import com.votify.backend.strategies.RankingBasicoStrategy;
import com.votify.backend.strategies.RankingMulticriterioStrategy;
import org.springframework.stereotype.Service;

import java.util.EnumMap;
import java.util.List;
import java.util.Map;

@Service
public class RankingPonderadoService {

    private final VotacionRepository votacionRepository;

    // Strategy Pattern: mapa de estrategias de cálculo de ranking por tipo de mecánica
    private final Map<TipoMecanica, EstrategiaRankingPonderado> estrategiasRanking;

    public RankingPonderadoService(VotacionRepository votacionRepository,
                                    RankingBasicoStrategy rankingBasico,
                                    RankingMulticriterioStrategy rankingMulticriterio) {
        this.votacionRepository = votacionRepository;

        this.estrategiasRanking = new EnumMap<>(TipoMecanica.class);
        this.estrategiasRanking.put(TipoMecanica.ESTANDAR,     rankingBasico);
        this.estrategiasRanking.put(TipoMecanica.REPARTO,      rankingBasico);
        this.estrategiasRanking.put(TipoMecanica.RANKING,      rankingBasico);
        this.estrategiasRanking.put(TipoMecanica.MULTICRITERIO, rankingMulticriterio);
    }

    public List<RankingPonderadoDTO> calcularRankingPonderado(Long idVotacion, String filtro) {
        Votacion votacion = votacionRepository.findById(idVotacion)
            .orElseThrow(() -> new RuntimeException("Votación no encontrada: " + idVotacion));

        // Strategy Pattern: selecciona y ejecuta la estrategia correcta sin condicionales
        EstrategiaRankingPonderado estrategia = estrategiasRanking
            .getOrDefault(votacion.getTipoMecanica(), estrategiasRanking.get(TipoMecanica.ESTANDAR));

        return estrategia.calcular(idVotacion, filtro);
    }
}
