package com.votify.backend.services;

import java.util.Optional;
import org.springframework.stereotype.Service;
import com.votify.backend.models.Evento;
import com.votify.backend.factories.EventoFactory;
import com.votify.backend.repositories.EventoRepository;

@Service
public class EventoService {
    
    private final EventoRepository eventoRepository;
    private final EventoFactory eventoFactory;

    public EventoService(EventoRepository eventoRepository, EventoFactory eventoFactory) {
        this.eventoRepository = eventoRepository;
        this.eventoFactory = eventoFactory;
    }
    
    // REGLA DE CREACIÓN
    public Evento crearEvento(Evento evento) {
        Evento eventoEnsamblado = eventoFactory.fabricarEventoNuevo(evento);
        return eventoRepository.save(eventoEnsamblado);
    }

    // REGLA DE ELIMINACIÓN/CANCELACIÓN
    public Evento eliminarOCancelarEvento(Long id) {
        Optional<Evento> eventoEncontrado = eventoRepository.findById(id);

        if (eventoEncontrado.isPresent()) {
            Evento evento = eventoEncontrado.get();

            if (evento.getEstado().equals("EN_PROCESO") || evento.getEstado().equals("FINALIZADO")) {
                evento.setEstado("CANCELADO");
                return eventoRepository.save(evento);
            } else {
                eventoRepository.deleteById(id);
                return null;
            }
        }

        throw new RuntimeException("El evento no existe");
    }

    // REGLA DE EDICIÓN
    public Evento editarEvento(Long id, Evento eventoActualizado) {
        Optional<Evento> eventoEncontrado = eventoRepository.findById(id);

        if (eventoEncontrado.isPresent()) {
            Evento evento = eventoEncontrado.get();

            evento.setNombre(eventoActualizado.getNombre());
            evento.setDescripcion(eventoActualizado.getDescripcion());
            evento.setFechaInicioVotacion(eventoActualizado.getFechaInicioVotacion());
            evento.setFechaFinVotacion(eventoActualizado.getFechaFinVotacion());

            if (evento.getEstado().equals("CREADO")) {
                evento.setReglasVotacion(eventoActualizado.getReglasVotacion());
            }

            return eventoRepository.save(evento);
        }

        throw new RuntimeException("El evento no existe");
    }

}
