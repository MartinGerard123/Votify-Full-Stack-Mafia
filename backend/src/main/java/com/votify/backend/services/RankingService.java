package com.votify.backend.services;

import com.votify.backend.models.dto.RankingDTO;
import com.votify.backend.models.dto.ProgresoVotacionDTO;
import com.votify.backend.models.dto.ItemProgresoDTO;
import com.votify.backend.models.dto.RankingPonderadoDTO;
import com.votify.backend.models.Votacion;
import com.votify.backend.models.TipoMecanica;
import com.votify.backend.repositories.VotoRepository;
import com.votify.backend.repositories.VotacionRepository;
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

    @Autowired
    private VotacionRepository votacionRepository;

    @Autowired
    private RankingPonderadoService rankingPonderadoService;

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

    public ProgresoVotacionDTO obtenerProgresoVotacion(Long idVotacion) {
        Votacion votacion = votacionRepository.findById(idVotacion)
            .orElseThrow(() -> new RuntimeException("Votación no encontrada"));
            
        int participacion = votoRepository.contarParticipacionPorVotacion(idVotacion);
        
        List<ItemProgresoDTO> rankingItems = new ArrayList<>();
        
        TipoMecanica mecanica = votacion.getTipoMecanica();
        if (mecanica == TipoMecanica.MULTICRITERIO) {
            List<RankingPonderadoDTO> ponderado = rankingPonderadoService.calcularRankingPonderado(idVotacion);
            for (RankingPonderadoDTO r : ponderado) {
                rankingItems.add(new ItemProgresoDTO(r.getIdProyecto(), r.getTituloProyecto(), r.getNotaFinalPonderada()));
            }
        } else if (mecanica == TipoMecanica.ESTANDAR) {
            List<RankingDTO> promedios = votoRepository.obtenerRankingPromedio(idVotacion);
            for (RankingDTO r : promedios) {
                rankingItems.add(new ItemProgresoDTO(r.getIdProyecto(), r.getTituloProyecto(), r.getPuntuacionTotal()));
            }
        } else {
            List<RankingDTO> sumas = votoRepository.obtenerRankingSimplificado(idVotacion);
            for (RankingDTO r : sumas) {
                rankingItems.add(new ItemProgresoDTO(r.getIdProyecto(), r.getTituloProyecto(), r.getPuntuacionTotal()));
            }
        }
        
        ProgresoVotacionDTO dto = new ProgresoVotacionDTO();
        dto.setEstado(votacion.calcularEstadoReal());
        dto.setFechaCierre(votacion.getFin());
        dto.setParticipacionTotal(participacion);
        dto.setMecanica(mecanica.name());
        dto.setRanking(rankingItems);
        
        return dto;
    }
}