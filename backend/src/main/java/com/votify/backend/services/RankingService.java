package com.votify.backend.services;

import com.votify.backend.models.dto.RankingDTO;
import com.votify.backend.repositories.VotoRepository;
import com.votify.backend.models.Rol;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.HashMap;
import java.util.ArrayList;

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

    public List<Map<String, String>> obtenerComentarios(Long idProyecto) {
        List<Object[]> resultados = votoRepository.findComentariosByIdProyecto(idProyecto);
        List<Map<String, String>> comentarios = new ArrayList<>();
        for (Object[] row : resultados) {
            Map<String, String> map = new HashMap<>();
            map.put("categoria", row[0] != null ? row[0].toString() : "Categoría");
            map.put("comentario", row[1] != null ? row[1].toString() : "");
            comentarios.add(map);
        }
        return comentarios;
    }
}