package com.votify.backend.strategies;

import com.votify.backend.models.dto.RankingPonderadoDTO;
import java.util.List;

public interface EstrategiaRankingPonderado {
    List<RankingPonderadoDTO> calcular(Long idVotacion, String filtro);
}

