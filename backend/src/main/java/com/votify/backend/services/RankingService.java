package com.votify.backend.services;

import com.votify.backend.models.dto.RankingDTO;
import com.votify.backend.repositories.VotoRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import java.util.List;

@Service
public class RankingService {

    @Autowired
    private VotoRepository votoRepository;

    public List<RankingDTO> calcularRanking(Long idVotacion) {
        return votoRepository.obtenerRankingSimplificado(idVotacion);
    }
}