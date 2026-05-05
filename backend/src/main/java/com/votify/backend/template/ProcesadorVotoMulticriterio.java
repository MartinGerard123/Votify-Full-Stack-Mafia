package com.votify.backend.template;

import com.votify.backend.factories.VotoFactory;
import com.votify.backend.models.DetalleVotoMulticriterio;
import com.votify.backend.models.Proyecto;
import com.votify.backend.models.Votacion;
import com.votify.backend.models.Voto;
import com.votify.backend.models.dto.NotaCriterioDTO;
import com.votify.backend.repositories.DetalleVotoMulticriterioRepository;
import com.votify.backend.repositories.ProyectoRepository;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.repositories.VotoRepository;

import java.util.List;

/**
 * Template Method Pattern.
 * Define el esqueleto del algoritmo para procesar un voto multicriterio.
 * Las subclases implementan los pasos que dependen del tipo de DTO recibido.
 */
public abstract class ProcesadorVotoMulticriterio {

    protected final VotoRepository votoRepository;
    protected final DetalleVotoMulticriterioRepository detalleVotoMulticriterioRepository;
    protected final VotoFactory votoFactory;
    protected final VotacionRepository votacionRepository;
    protected final ProyectoRepository proyectoRepository;

    protected ProcesadorVotoMulticriterio(
            VotoRepository votoRepository,
            DetalleVotoMulticriterioRepository detalleVotoMulticriterioRepository,
            VotoFactory votoFactory,
            VotacionRepository votacionRepository,
            ProyectoRepository proyectoRepository) {
        this.votoRepository = votoRepository;
        this.detalleVotoMulticriterioRepository = detalleVotoMulticriterioRepository;
        this.votoFactory = votoFactory;
        this.votacionRepository = votacionRepository;
        this.proyectoRepository = proyectoRepository;
    }

    // Template method: define el algoritmo completo, no puede ser sobreescrito
    public final void procesar() {
        Votacion votacion = cargarVotacion();
        validarActiva(votacion);
        validarAutovoto(votacion);
        verificarNoDuplicado();
        double puntuacion = calcularPuntuacion();
        Voto voto = guardarVoto(puntuacion);
        guardarDetalles(voto.getId());
    }

    // Pasos abstractos: cada subclase los implementa según su DTO
    protected abstract Long getIdUsuario();
    protected abstract Long getIdVotacion();
    protected abstract Long getIdProyecto();
    protected abstract String getComentario();
    protected abstract List<NotaCriterioDTO> obtenerNotas();

    // Pasos comunes: iguales para todas las subclases
    private Votacion cargarVotacion() {
        return votacionRepository.findById(getIdVotacion())
            .orElseThrow(() -> new RuntimeException("Votación no encontrada"));
    }

    private void validarActiva(Votacion votacion) {
        String estado = votacion.calcularEstadoReal();
        if ("CERRADA".equals(estado))    throw new RuntimeException("La votación está cerrada");
        if ("PROGRAMADA".equals(estado)) throw new RuntimeException("La votación aún no ha comenzado");
    }

    private void validarAutovoto(Votacion votacion) {
        if (!votacion.getPermiteAutovoto()) {
            Proyecto proyecto = proyectoRepository.findById(getIdProyecto())
                .orElseThrow(() -> new RuntimeException("Proyecto no encontrado"));
            boolean esPropietario = proyecto.getParticipantes().stream()
                .anyMatch(p -> p.getId().equals(getIdUsuario()));
            if (esPropietario) throw new RuntimeException("No puedes votar por tu propio proyecto");
        }
    }

    private void verificarNoDuplicado() {
        if (votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(
                getIdUsuario(), getIdProyecto(), getIdVotacion()).isPresent()) {
            throw new RuntimeException("Ya has evaluado este proyecto en esta votación");
        }
    }

    private double calcularPuntuacion() {
        return obtenerNotas().stream()
            .mapToDouble(NotaCriterioDTO::getNota)
            .average()
            .orElse(0.0);
    }

    private Voto guardarVoto(double puntuacion) {
        Voto voto = votoFactory.fabricarVoto(
            getIdUsuario(), getIdVotacion(), getIdProyecto(), puntuacion, getComentario());
        return votoRepository.save(voto);
    }

    private void guardarDetalles(Long idVoto) {
        for (NotaCriterioDTO nota : obtenerNotas()) {
            DetalleVotoMulticriterio detalle = new DetalleVotoMulticriterio(
                idVoto, nota.getIdCriterio(), nota.getNota());
            detalleVotoMulticriterioRepository.save(detalle);
        }
    }
}
