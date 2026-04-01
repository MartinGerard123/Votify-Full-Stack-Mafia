package com.votify.backend.services;

import com.votify.backend.models.dto.RankingDTO;
import com.votify.backend.repositories.VotoRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.List;

@Service
public class RankingService {

    @Autowired
    private VotoRepository votoRepository;

    public List<RankingDTO> calcularRanking(Long idVotacion) {
        List<Object[]> resultadosRaw = votoRepository.obtenerRankingSimplificadoRaw(idVotacion);
        List<RankingDTO> rankingFinal = new ArrayList<>();

        for (Object[] fila : resultadosRaw) {
            Long idProyecto = ((Number) fila[0]).longValue();
            String titulo = (String) fila[1];
            Double puntuacion = ((Number) fila[2]).doubleValue();
            
            rankingFinal.add(new RankingDTO(idProyecto, titulo, puntuacion));
        }

        return rankingFinal;
    }
}
//esta clase es el cocinero, es quien, recibe las solicitudes del controlador y se encarga de hacer 
//los calculos necesarios para devolverle lo correcto al controlador...
