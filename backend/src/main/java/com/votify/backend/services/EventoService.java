package com.votify.backend.services;

import java.util.List; 
import java.util.Optional;
import org.springframework.stereotype.Service;
import com.votify.backend.models.Evento;
import com.votify.backend.factories.EventoFactory;
import com.votify.backend.repositories.EventoRepository;
import com.votify.backend.models.Rol;
import com.votify.backend.models.Usuario;
import com.votify.backend.models.ParticipanteEvento;
import com.votify.backend.repositories.UsuarioRepository;
import com.votify.backend.repositories.ParticipanteEventoRepository;
import com.votify.backend.factories.ParticipanteEventoFactory;

@Service
public class EventoService {
    
    private final EventoRepository eventoRepository;
    private final EventoFactory eventoFactory;
    private final UsuarioRepository usuarioRepository;
    private final ParticipanteEventoRepository participanteEventoRepository;
    private final ParticipanteEventoFactory participanteEventoFactory;

    public EventoService(EventoRepository eventoRepository, 
                         EventoFactory eventoFactory,
                         UsuarioRepository usuarioRepository,
                         ParticipanteEventoRepository participanteEventoRepository,
                         ParticipanteEventoFactory participanteEventoFactory) {
        this.eventoRepository = eventoRepository;
        this.eventoFactory = eventoFactory;
        this.usuarioRepository = usuarioRepository;
        this.participanteEventoRepository = participanteEventoRepository;
        this.participanteEventoFactory = participanteEventoFactory;
    }
    
    // 🔥 AÑADIDO: REGLA DE LECTURA (Obtener todos los eventos)
    public List<Evento> obtenerTodosLosEventos() {
        return eventoRepository.findAll();
    }

    // REGLA DE CREACIÓN
    public Evento crearEvento(Evento evento) {
        Evento eventoEnsamblado = eventoFactory.fabricarEventoNuevo(evento);
        eventoEnsamblado.setFechaInicioVotacion(evento.getFechaInicioVotacion());
        eventoEnsamblado.setFechaFinVotacion(evento.getFechaFinVotacion());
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

    // GESTIÓN DE ROLES
    public ParticipanteEvento asignarRolParticipante(Long idEvento, Long idUsuario, Rol rol) {
        Evento evento = eventoRepository.findById(idEvento)
            .orElseThrow(() -> new RuntimeException("Error: el evento no existe"));

        Usuario usuario = usuarioRepository.findById(idUsuario)
            .orElseThrow(() -> new RuntimeException("Error: el usuario no existe"));

        if (participanteEventoRepository.existsByUsuarioIdAndEventoId(idUsuario, idEvento)) {
            throw new RuntimeException("Error: Este usuario ya está participantdo en este evento con un rol asignado");
        }

        ParticipanteEvento nuevoParticipante = participanteEventoFactory.fabricarParticipante(usuario, evento, rol);

        return participanteEventoRepository.save(nuevoParticipante);
    }

    public ParticipanteEvento asignarRolParticipante(Long idEvento, String emailUsuario, Rol rol) {
        Evento evento = eventoRepository.findById(idEvento)
            .orElseThrow(() -> new RuntimeException("Error: el evento no existe"));

        Usuario usuario = usuarioRepository.findByEmail(emailUsuario)
            .orElseThrow(() -> new RuntimeException("Error: el usuario no existe"));

        if (participanteEventoRepository.existsByUsuarioIdAndEventoId(usuario.getId(), idEvento)) {
            throw new RuntimeException("Error: Este usuario ya está participante en este evento con un rol asignado");
        }

        ParticipanteEvento nuevoParticipante = participanteEventoFactory.fabricarParticipante(usuario, evento, rol);

        return participanteEventoRepository.save(nuevoParticipante);
    }

    // OBTENER TODOS LOS PARTICIPANTES DE UN EVENTO
    public List<ParticipanteEvento> obtenerParticipantesPorEvento(Long idEvento) {
        return participanteEventoRepository.findByEventoId(idEvento);
    }

    // ACTUALIZAR EL ROL DE UN PARTICIPANTE EXISTENTE
    public ParticipanteEvento actualizarRolParticipante(Long idParticipante, Rol nuevoRol) {
        ParticipanteEvento participante = participanteEventoRepository.findById(idParticipante)
            .orElseThrow(() -> new RuntimeException("Participante no encontrado"));
        
        participante.setRol(nuevoRol);
        return participanteEventoRepository.save(participante);
    }

    // ELIMINAR A UN PARTICIPANTE DEL EVENTO
    public void eliminarParticipante(Long idParticipante) {
        if (!participanteEventoRepository.existsById(idParticipante)) {
            throw new RuntimeException("El participante no existe");
        }
        participanteEventoRepository.deleteById(idParticipante);
    }
}
