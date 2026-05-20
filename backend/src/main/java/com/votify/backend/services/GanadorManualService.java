package com.votify.backend.services;

import com.votify.backend.models.GanadorManual;
import com.votify.backend.models.Proyecto;
import com.votify.backend.models.dto.AsignarGanadorDTO;
import com.votify.backend.models.dto.GanadorManualDTO;
import com.votify.backend.repositories.GanadorManualRepository;
import com.votify.backend.repositories.ProyectoRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;
import java.util.stream.Collectors;

@Service
public class GanadorManualService {

    private final GanadorManualRepository ganadorManualRepository;
    private final ProyectoRepository proyectoRepository;

    public GanadorManualService(GanadorManualRepository ganadorManualRepository,
                                 ProyectoRepository proyectoRepository) {
        this.ganadorManualRepository = ganadorManualRepository;
        this.proyectoRepository = proyectoRepository;
    }

    // Asignar o reemplazar ganador manual en una posicion
    @Transactional
    public GanadorManualDTO asignarGanador(Long idVotacion, AsignarGanadorDTO dto) {

        // Si ya existe una asignacion para esta posicion, la eliminamos
        ganadorManualRepository.findByIdVotacionAndPosicion(idVotacion, dto.getPosicion())
            .ifPresent(g -> ganadorManualRepository.delete(g));

        // Si el proyecto ya estaba en otra posicion, lo eliminamos
        ganadorManualRepository.findByIdVotacionAndIdProyecto(idVotacion, dto.getIdProyecto())
            .ifPresent(g -> ganadorManualRepository.delete(g));

        GanadorManual ganador = new GanadorManual();
        ganador.setIdVotacion(idVotacion);
        ganador.setIdProyecto(dto.getIdProyecto());
        ganador.setPosicion(dto.getPosicion());
        ganador.setAsignadoPor(dto.getAsignadoPor());
        ganador.setFechaAsignacion(LocalDateTime.now());
        ganador.setJustificacion(dto.getJustificacion());

        GanadorManual guardado = ganadorManualRepository.save(ganador);
        return toDTO(guardado);
    }

    // Obtener ganadores manuales de una votacion
    public List<GanadorManualDTO> obtenerGanadores(Long idVotacion) {
        return ganadorManualRepository.findByIdVotacionOrderByPosicionAsc(idVotacion)
            .stream()
            .map(this::toDTO)
            .collect(Collectors.toList());
    }

    // Eliminar un ganador manual por su ID
    @Transactional
    public void eliminarGanador(Long idGanador) {
        ganadorManualRepository.deleteById(idGanador);
    }

    // Revertir todos los ganadores manuales de una votacion (volver al automatico)
    @Transactional
    public void revertirAAutomatico(Long idVotacion) {
        ganadorManualRepository.deleteByIdVotacion(idVotacion);
    }

    // Verificar si una votacion tiene ganadores manuales
    public boolean tieneGanadoresManales(Long idVotacion) {
        return ganadorManualRepository.existsByIdVotacion(idVotacion);
    }

    private GanadorManualDTO toDTO(GanadorManual g) {
        String nombreProyecto = proyectoRepository.findById(g.getIdProyecto())
            .map(Proyecto::getTitulo)
            .orElse("Proyecto desconocido");

        return new GanadorManualDTO(
            g.getId(),
            g.getIdVotacion(),
            g.getIdProyecto(),
            nombreProyecto,
            g.getPosicion(),
            g.getAsignadoPor(),
            g.getFechaAsignacion(),
            g.getJustificacion()
        );
    }
}