package com.votify.backend.strategies;

import com.votify.backend.models.Proyecto;
import com.votify.backend.models.Rol;
import com.votify.backend.models.VotacionCriterio;
import com.votify.backend.models.dto.RankingPonderadoDTO;
import com.votify.backend.repositories.DetalleVotoMulticriterioRepository;
import com.votify.backend.repositories.ProyectoRepository;
import com.votify.backend.repositories.VotacionCriterioRepository;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.List;

@Component
public class RankingMulticriterioStrategy implements EstrategiaRankingPonderado {

    private final VotacionCriterioRepository criterioRepository;
    private final DetalleVotoMulticriterioRepository detalleMulticriterioRepo;
    private final ProyectoRepository proyectoRepository;

    public RankingMulticriterioStrategy(VotacionCriterioRepository criterioRepository,
                                         DetalleVotoMulticriterioRepository detalleMulticriterioRepo,
                                         ProyectoRepository proyectoRepository) {
        this.criterioRepository    = criterioRepository;
        this.detalleMulticriterioRepo = detalleMulticriterioRepo;
        this.proyectoRepository    = proyectoRepository;
    }

    @Override
    public List<RankingPonderadoDTO> calcular(Long idVotacion, String filtro) {
        List<VotacionCriterio> criterios = criterioRepository.findByIdVotacion(idVotacion);
        if (criterios.isEmpty()) {
            throw new RuntimeException("Esta votación no tiene criterios configurados");
        }

        List<Long> idProyectos = detalleMulticriterioRepo.findProyectosConVotosMulticriterio(idVotacion);
        if (idProyectos.isEmpty()) return new ArrayList<>();

        List<RankingPonderadoDTO> ranking = new ArrayList<>();

        List<Rol> rolesFiltro = null;
        if ("POPULAR".equalsIgnoreCase(filtro)) {
            rolesFiltro = Arrays.asList(Rol.PUBLICO, Rol.PARTICIPANTE);
        } else if ("EXPERTA".equalsIgnoreCase(filtro)) {
            rolesFiltro = Arrays.asList(Rol.JURADO);
        }

        for (Long idProyecto : idProyectos) {
            Proyecto proyecto = proyectoRepository.findById(idProyecto)
                .orElseThrow(() -> new RuntimeException("Proyecto no encontrado: " + idProyecto));

            double notaFinal = 0.0;
            List<RankingPonderadoDTO.DesgloseCriterioDTO> desglose = new ArrayList<>();

            for (VotacionCriterio vc : criterios) {
                Long idCriterio = vc.getIdCriterio();
                Double peso     = vc.getPeso();
                String nombre   = vc.getNombre();

                Double notaMedia;
                if (rolesFiltro != null) {
                    notaMedia = detalleMulticriterioRepo.promedioNotaPorProyectoYCriterioYRoles(idProyecto, idVotacion, idCriterio, rolesFiltro);
                } else {
                    notaMedia = detalleMulticriterioRepo.promedioNotaPorProyectoYCriterio(idProyecto, idVotacion, idCriterio);
                }

                if (notaMedia == null) notaMedia = 0.0;

                double aportacion = notaMedia * (peso / 100.0);
                notaFinal += aportacion;

                desglose.add(new RankingPonderadoDTO.DesgloseCriterioDTO(
                    nombre,
                    Math.round(notaMedia * 100.0) / 100.0,
                    peso,
                    Math.round(aportacion * 100.0) / 100.0
                ));
            }

            RankingPonderadoDTO entrada = new RankingPonderadoDTO();
            entrada.setIdProyecto(idProyecto);
            entrada.setTituloProyecto(proyecto.getTitulo());
            entrada.setNotaFinalPonderada(Math.round(notaFinal * 100.0) / 100.0);
            entrada.setDesglose(desglose);
            ranking.add(entrada);
        }

        ranking.sort(Comparator.comparingDouble(RankingPonderadoDTO::getNotaFinalPonderada).reversed());
        for (int i = 0; i < ranking.size(); i++) ranking.get(i).setPosicion(i + 1);
        return ranking;
    }
}
