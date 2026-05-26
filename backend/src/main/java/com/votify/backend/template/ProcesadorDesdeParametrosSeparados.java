package com.votify.backend.template;

import com.votify.backend.factories.VotoFactory;
import com.votify.backend.models.dto.NotaCriterioDTO;
import com.votify.backend.repositories.DetalleVotoMulticriterioRepository;
import com.votify.backend.repositories.ProyectoRepository;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.repositories.VotoRepository;

import java.util.List;

/**
 * Implementación concreta del Template Method para llamadas internas al servicio,
 * donde los datos llegan como parámetros individuales en lugar de un DTO de request HTTP.
 */
public class ProcesadorDesdeParametrosSeparados extends ProcesadorVotoMulticriterio {

    private final Long idUsuario;
    private final Long idVotacion;
    private final Long idProyecto;
    private final String comentario;
    private final List<NotaCriterioDTO> notas;

    public ProcesadorDesdeParametrosSeparados(
            Long idUsuario,
            Long idVotacion,
            Long idProyecto,
            String comentario,
            List<NotaCriterioDTO> notas,
            VotoRepository votoRepository,
            DetalleVotoMulticriterioRepository detalleVotoMulticriterioRepository,
            VotoFactory votoFactory,
            VotacionRepository votacionRepository,
            ProyectoRepository proyectoRepository) {
        super(votoRepository, detalleVotoMulticriterioRepository, votoFactory, votacionRepository, proyectoRepository);
        this.idUsuario  = idUsuario;
        this.idVotacion = idVotacion;
        this.idProyecto = idProyecto;
        this.comentario = comentario;
        this.notas      = notas;
    }

    @Override protected Long   getIdUsuario()  { return idUsuario; }
    @Override protected Long   getIdVotacion() { return idVotacion; }
    @Override protected Long   getIdProyecto() { return idProyecto; }
    @Override protected String getComentario() { return comentario; }

    @Override
    protected List<NotaCriterioDTO> obtenerNotas() {
        return notas;
    }
}
