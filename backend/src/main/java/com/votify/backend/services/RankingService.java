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

    // Método que será llamado por el controlador
    public List<RankingDTO> calcularRanking(Long idVotacion) {
        // En el futuro, aquí meteremos la lógica compleja de baremos y pesos.
        // Por ahora (MVP), solo llamamos a la consulta simplificada.
        return votoRepository.obtenerRankingSimplificado(idVotacion);
    }
}
//esta clase es el cocinero, es quien, recibe las solicitudes del controlador y se encarga de hacer 
//los calculos necesarios para devolverle lo correcto al controlador...
