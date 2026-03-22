package com.votify.backend.services;

import java.util.Optional;
import org.springframework.stereotype.Service;
import com.votify.backend.models.Evento;
import com.votify.backend.repositories.EventoRepository;

@Service
public class EventoService {
    
    private final EventoRepository eventoRepository;

    public EventoService(EventoRepository eventoRepository) {
        this.eventoRepository = eventoRepository;
    }
    
    // REGLA DE CREACIÓN
    public Evento crearEvento(Evento evento) {
        evento.setEstado("CREADO");
        return eventoRepository.save(evento);
    }

    // REGLA DE ELIMINACIÓN
    public Evento eliminarEvento(Long id) {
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

}
