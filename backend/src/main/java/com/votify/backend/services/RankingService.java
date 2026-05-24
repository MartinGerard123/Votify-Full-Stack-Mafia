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
        Votacion votacion = votacionRepository.findById(idVotacion)
            .orElseThrow(() -> new RuntimeException("Votación no encontrada"));
            
        TipoMecanica mecanica = votacion.getTipoMecanica();
        
        List<Rol> roles = null;
        if ("POPULAR".equalsIgnoreCase(filtro)) {
            roles = Arrays.asList(Rol.PUBLICO, Rol.PARTICIPANTE);
        } else if ("EXPERTA".equalsIgnoreCase(filtro)) {
            roles = Arrays.asList(Rol.JURADO);
        }

        if (mecanica == TipoMecanica.MULTICRITERIO) {
            List<RankingPonderadoDTO> ponderado = rankingPonderadoService.calcularRankingPonderado(idVotacion, filtro);
            List<RankingDTO> res = new ArrayList<>();
            for (RankingPonderadoDTO rp : ponderado) {
                res.add(new RankingDTO(rp.getIdProyecto(), rp.getTituloProyecto(), rp.getNotaFinalPonderada()));
            }
            return res;
        } else if (mecanica == TipoMecanica.ESTANDAR) {
            if (roles != null) {
                return votoRepository.obtenerRankingPromedioPorRoles(idVotacion, roles);
            }
            return votoRepository.obtenerRankingPromedio(idVotacion);
        } else {
            if (roles != null) {
                return votoRepository.obtenerRankingPorRoles(idVotacion, roles);
            }
            return votoRepository.obtenerRankingSimplificado(idVotacion);
        }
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
        
        ProgresoVotacionDTO dto = new ProgresoVotacionDTO();
        dto.setEstado(votacion.calcularEstadoReal());
        dto.setFechaCierre(votacion.getFin());
        dto.setParticipacionTotal(participacion);
        dto.setMecanica(votacion.getTipoMecanica().name());
        dto.setEsPopular(votacion.isVotacionPopular());
        dto.setEsExperta(votacion.isVotacionExperta());

        dto.setRankingPopular(new ArrayList<>());
        dto.setRankingExperto(new ArrayList<>());

        TipoMecanica mecanica = votacion.getTipoMecanica();

        if (votacion.isVotacionPopular()) {
            List<Rol> rolesPopular = Arrays.asList(Rol.PUBLICO, Rol.PARTICIPANTE);
            dto.setRankingPopular(obtenerItemsProgreso(idVotacion, mecanica, rolesPopular, "POPULAR"));
        }

        if (votacion.isVotacionExperta()) {
            List<Rol> rolesExperto = Arrays.asList(Rol.JURADO);
            dto.setRankingExperto(obtenerItemsProgreso(idVotacion, mecanica, rolesExperto, "EXPERTA"));
        }
        
        return dto;
    }

    private List<ItemProgresoDTO> obtenerItemsProgreso(Long idVotacion, TipoMecanica mecanica, List<Rol> roles, String filtro) {
        List<ItemProgresoDTO> items = new ArrayList<>();
        if (mecanica == TipoMecanica.MULTICRITERIO) {
            List<RankingPonderadoDTO> ponderado = rankingPonderadoService.calcularRankingPonderado(idVotacion, filtro);
            for (RankingPonderadoDTO r : ponderado) {
                items.add(new ItemProgresoDTO(r.getIdProyecto(), r.getTituloProyecto(), r.getNotaFinalPonderada()));
            }
        } else if (mecanica == TipoMecanica.ESTANDAR) {
            List<RankingDTO> promedios = votoRepository.obtenerRankingPromedioPorRoles(idVotacion, roles);
            for (RankingDTO r : promedios) {
                items.add(new ItemProgresoDTO(r.getIdProyecto(), r.getTituloProyecto(), r.getPuntuacionTotal()));
            }
        } else {
            List<RankingDTO> sumas = votoRepository.obtenerRankingPorRoles(idVotacion, roles);
            for (RankingDTO r : sumas) {
                items.add(new ItemProgresoDTO(r.getIdProyecto(), r.getTituloProyecto(), r.getPuntuacionTotal()));
            }
        }
        return items;
    }
}