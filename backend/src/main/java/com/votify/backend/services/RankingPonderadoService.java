package com.votify.backend.services;

import com.votify.backend.models.Proyecto;
import com.votify.backend.models.Votacion;
import com.votify.backend.models.VotacionCriterio;
import com.votify.backend.models.dto.RankingDTO;
import com.votify.backend.models.dto.RankingPonderadoDTO;
import com.votify.backend.repositories.DetalleVotoMulticriterioRepository;
import com.votify.backend.repositories.ProyectoRepository;
import com.votify.backend.repositories.VotacionCriterioRepository;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.repositories.VotoRepository;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

@Service
public class RankingPonderadoService {

    private final VotoRepository                     votoRepository;
    private final VotacionRepository                 votacionRepository;
    private final VotacionCriterioRepository         criterioRepository;
    private final DetalleVotoMulticriterioRepository detalleMulticriterioRepo;
    private final ProyectoRepository                 proyectoRepository;

    public RankingPonderadoService(VotoRepository votoRepository,
                                    VotacionRepository votacionRepository,
                                    VotacionCriterioRepository criterioRepository,
                                    DetalleVotoMulticriterioRepository detalleMulticriterioRepo,
                                    ProyectoRepository proyectoRepository) {
        this.votoRepository           = votoRepository;
        this.votacionRepository       = votacionRepository;
        this.criterioRepository       = criterioRepository;
        this.detalleMulticriterioRepo = detalleMulticriterioRepo;
        this.proyectoRepository       = proyectoRepository;
    }

    public List<RankingPonderadoDTO> calcularRankingPonderado(Long idVotacion) {
        Votacion votacion = votacionRepository.findById(idVotacion)
            .orElseThrow(() -> new RuntimeException("Votación no encontrada: " + idVotacion));

        if (votacion.getTipoMecanica() != null &&
            votacion.getTipoMecanica().name().equals("MULTICRITERIO")) {
            return calcularRankingMulticriterio(idVotacion);
        }

        return calcularRankingBasico(idVotacion);
    }

    // Ranking básico para ESTANDAR, REPARTO, RANKING
    private List<RankingPonderadoDTO> calcularRankingBasico(Long idVotacion) {
        List<RankingDTO> rankingBasico = votoRepository.obtenerRankingSimplificado(idVotacion);
        if (rankingBasico.isEmpty()) return new ArrayList<>();

        List<RankingPonderadoDTO> ranking = new ArrayList<>();
        for (RankingDTO item : rankingBasico) {
            RankingPonderadoDTO entrada = new RankingPonderadoDTO();
            entrada.setIdProyecto(item.getIdProyecto());
            entrada.setTituloProyecto(item.getTituloProyecto());
            double nota = item.getPuntuacionTotal() != null ? item.getPuntuacionTotal() : 0.0;
            entrada.setNotaFinalPonderada(Math.round(nota * 100.0) / 100.0);
            ranking.add(entrada);
        }

        ranking.sort(Comparator.comparingDouble(RankingPonderadoDTO::getNotaFinalPonderada).reversed());
        for (int i = 0; i < ranking.size(); i++) ranking.get(i).setPosicion(i + 1);
        return ranking;
    }

    // Ranking ponderado para MULTICRITERIO
    // Fórmula: NotaFinal = Σ( NotaMedia(criterio_n) × (Peso_n / 100) )
    private List<RankingPonderadoDTO> calcularRankingMulticriterio(Long idVotacion) {
        // Obtener criterios de la votación (desde votacion_criterio → criterio)
        List<VotacionCriterio> criterios = criterioRepository.findByIdVotacion(idVotacion);
        if (criterios.isEmpty()) {
            throw new RuntimeException("Esta votación no tiene criterios configurados");
        }

        List<Long> idProyectos = detalleMulticriterioRepo.findProyectosConVotosMulticriterio(idVotacion);
        if (idProyectos.isEmpty()) return new ArrayList<>();

        List<RankingPonderadoDTO> ranking = new ArrayList<>();

        for (Long idProyecto : idProyectos) {
            Proyecto proyecto = proyectoRepository.findById(idProyecto)
                .orElseThrow(() -> new RuntimeException("Proyecto no encontrado: " + idProyecto));

            double notaFinal = 0.0;
            List<RankingPonderadoDTO.DesgloseCriterioDTO> desglose = new ArrayList<>();

            for (VotacionCriterio vc : criterios) {
                // Usar el id del criterio (id_criterio en votacion_criterio)
                Long idCriterio = vc.getIdCriterio();
                Double peso     = vc.getPeso();
                String nombre   = vc.getNombre(); // viene del join con criterio

                Double notaMedia = detalleMulticriterioRepo
                    .promedioNotaPorProyectoYCriterio(idProyecto, idVotacion, idCriterio);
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