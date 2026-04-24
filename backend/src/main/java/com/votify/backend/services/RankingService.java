package com.votify.backend.services;

import com.votify.backend.models.dto.RankingDTO;
import com.votify.backend.repositories.VotoRepository;
import com.votify.backend.models.Rol;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import java.util.Arrays;
import java.util.List;

@Service
public class RankingService {

    @Autowired
    private VotoRepository votoRepository;

    public List<RankingDTO> calcularRanking(Long idVotacion, String filtro) {
        if ("POPULAR".equalsIgnoreCase(filtro)) {
            List<Rol> roles = Arrays.asList(Rol.PUBLICO, Rol.PARTICIPANTE);
            return votoRepository.obtenerRankingPorRoles(idVotacion, roles);
        } else if ("EXPERTA".equalsIgnoreCase(filtro)) {
            List<Rol> roles = Arrays.asList(Rol.JURADO);
            return votoRepository.obtenerRankingPorRoles(idVotacion, roles);
        }
        
        return votoRepository.obtenerRankingSimplificado(idVotacion);
    }
}