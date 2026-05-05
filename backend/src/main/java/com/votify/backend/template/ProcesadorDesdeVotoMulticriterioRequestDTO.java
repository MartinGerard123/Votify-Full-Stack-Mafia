package com.votify.backend.template;

import com.votify.backend.factories.VotoFactory;
import com.votify.backend.models.dto.NotaCriterioDTO;
import com.votify.backend.models.dto.VotoMulticriterioRequestDTO;
import com.votify.backend.repositories.DetalleVotoMulticriterioRepository;
import com.votify.backend.repositories.ProyectoRepository;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.repositories.VotoRepository;

import java.util.List;

/**
 * Implementación concreta del Template Method para VotoMulticriterioRequestDTO.
 * Este DTO ya usa directamente el tipo común NotaCriterioDTO, sin conversión.
 */
public class ProcesadorDesdeVotoMulticriterioRequestDTO extends ProcesadorVotoMulticriterio {

    private final VotoMulticriterioRequestDTO dto;

    public ProcesadorDesdeVotoMulticriterioRequestDTO(
            VotoMulticriterioRequestDTO dto,
            VotoRepository votoRepository,
            DetalleVotoMulticriterioRepository detalleVotoMulticriterioRepository,
            VotoFactory votoFactory,
            VotacionRepository votacionRepository,
            ProyectoRepository proyectoRepository) {
        super(votoRepository, detalleVotoMulticriterioRepository, votoFactory, votacionRepository, proyectoRepository);
        this.dto = dto;
    }

    @Override protected Long getIdUsuario()    { return dto.getIdUsuario(); }
    @Override protected Long getIdVotacion()   { return dto.getIdVotacion(); }
    @Override protected Long getIdProyecto()   { return dto.getIdProyecto(); }
    @Override protected String getComentario() { return dto.getComentario(); }

    @Override
    protected List<NotaCriterioDTO> obtenerNotas() {
        return dto.getNotas();
    }
}
