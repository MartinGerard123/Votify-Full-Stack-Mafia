package com.votify.backend.services;

import com.votify.backend.models.dto.RankingDTO;
import com.votify.backend.models.dto.RankingPonderadoDTO;
import com.votify.backend.repositories.VotoRepository;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

@Service
public class RankingPonderadoService {

    private final VotoRepository votoRepository;

    public RankingPonderadoService(VotoRepository votoRepository) {
        this.votoRepository = votoRepository;
    }

    // CALCULAR EL RANKING DE UNA VOTACIÓN
    // Versión inicial: suma directa de puntuaciones (sin baremo).
    // Cuando el equipo complete el módulo de Baremo, se actualizará
    // para aplicar la fórmula ponderada: Σ(NotaCriterio_n × Peso_n / 100)
    public List<RankingPonderadoDTO> calcularRankingPonderado(Long idVotacion) {

        List<RankingDTO> rankingBasico = votoRepository.obtenerRankingSimplificado(idVotacion);

        if (rankingBasico.isEmpty()) {
            return new ArrayList<>();
        }

        List<RankingPonderadoDTO> ranking = new ArrayList<>();

        for (RankingDTO item : rankingBasico) {
            RankingPonderadoDTO entrada = new RankingPonderadoDTO();
            entrada.setIdProyecto(item.getIdProyecto());
            entrada.setTituloProyecto(item.getTituloProyecto());
            double nota = item.getPuntuacionTotal() != null ? item.getPuntuacionTotal() : 0.0;
            entrada.setNotaFinalPonderada(Math.round(nota * 100.0) / 100.0);
            ranking.add(entrada);
        }

        // Ordenar de mayor a menor puntuación
        ranking.sort(Comparator.comparingDouble(RankingPonderadoDTO::getNotaFinalPonderada).reversed());

        // Asignar posición (1 = primero)
        for (int i = 0; i < ranking.size(); i++) {
            ranking.get(i).setPosicion(i + 1);
        }

        return ranking;
    }
}