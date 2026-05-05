package com.votify.backend.template;

import com.votify.backend.factories.VotoFactory;
import com.votify.backend.models.dto.NotaCriterioDTO;
import com.votify.backend.models.dto.VotoMulticriterioDTO;
import com.votify.backend.repositories.DetalleVotoMulticriterioRepository;
import com.votify.backend.repositories.ProyectoRepository;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.repositories.VotoRepository;

import java.util.List;
import java.util.stream.Collectors;

/**
 * Implementación concreta del Template Method para VotoMulticriterioDTO.
 * Adapta el DTO (con su clase interna NotaCriterioDTO) al contrato del procesador.
 */
public class ProcesadorDesdeVotoMulticriterioDTO extends ProcesadorVotoMulticriterio {

    private final VotoMulticriterioDTO dto;

    public ProcesadorDesdeVotoMulticriterioDTO(
            VotoMulticriterioDTO dto,
            VotoRepository votoRepository,
            DetalleVotoMulticriterioRepository detalleVotoMulticriterioRepository,
            VotoFactory votoFactory,
            VotacionRepository votacionRepository,
            ProyectoRepository proyectoRepository) {
        super(votoRepository, detalleVotoMulticriterioRepository, votoFactory, votacionRepository, proyectoRepository);
        this.dto = dto;
    }

    @Override protected Long getIdUsuario()   { return dto.getIdUsuario(); }
    @Override protected Long getIdVotacion()  { return dto.getIdVotacion(); }
    @Override protected Long getIdProyecto()  { return dto.getIdProyecto(); }
    @Override protected String getComentario() { return dto.getComentario(); }

    @Override
    protected List<NotaCriterioDTO> obtenerNotas() {
        // Convierte la clase interna VotoMulticriterioDTO.NotaCriterioDTO al tipo común
        return dto.getNotas().stream()
            .map(n -> new NotaCriterioDTO(n.getIdCriterio(), n.getNota()))
            .collect(Collectors.toList());
    }
}
