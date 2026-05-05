package com.votify.backend.strategies;

import com.votify.backend.models.dto.RankingDTO;
import com.votify.backend.models.dto.RankingPonderadoDTO;
import com.votify.backend.repositories.VotoRepository;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

@Component
public class RankingBasicoStrategy implements EstrategiaRankingPonderado {

    private final VotoRepository votoRepository;

    public RankingBasicoStrategy(VotoRepository votoRepository) {
        this.votoRepository = votoRepository;
    }

    @Override
    public List<RankingPonderadoDTO> calcular(Long idVotacion) {
        List<RankingDTO> rankingBasico = votoRepository.obtenerRankingSimplificado(idVotacion);
        if (rankingBasico.isEmpty()) return new ArrayList<>();

        List<RankingPonderadoDTO> ranking = new ArrayList<>();
        for (RankingDTO item : rankingBasico) {
            RankingPonderadoDTO entrada = new RankingPonderadoDTO();
            entrada.setIdProyecto(item.getIdProyecto());
            entrada.setTituloProyecto(item.getTituloProyecto());
            double nota = item.getPuntuacionTotal() != null ? item.getPuntuacionTotal() : 0.0;
            entrada.setNotaFinalPonderada(Math.round(nota * 100.0) / 100.0);
            ranking.add(entrada);
        }

        ranking.sort(Comparator.comparingDouble(RankingPonderadoDTO::getNotaFinalPonderada).reversed());
        for (int i = 0; i < ranking.size(); i++) ranking.get(i).setPosicion(i + 1);
        return ranking;
    }
}
