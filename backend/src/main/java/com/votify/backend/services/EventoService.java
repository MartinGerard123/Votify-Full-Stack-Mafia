package com.votify.backend.services;

import java.util.List; 
import java.util.Optional;
import java.util.stream.Collectors;
import org.springframework.transaction.annotation.Transactional;

import org.springframework.stereotype.Service;

import com.votify.backend.factories.EventoFactory;
import com.votify.backend.factories.ParticipanteEventoFactory;
import com.votify.backend.models.Evento;
import com.votify.backend.models.ParticipanteEvento;
import com.votify.backend.models.Rol;
import com.votify.backend.models.Usuario;
import com.votify.backend.repositories.EventoRepository;
import com.votify.backend.repositories.ParticipanteEventoRepository;
import com.votify.backend.repositories.UsuarioRepository;
import com.votify.backend.models.dto.EventoDTO;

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
    
    // OBTENER TODOS LOS EVENTOS
    public List<Evento> obtenerTodosLosEventos() {
        return eventoRepository.findAll();
    }

    // OBTENER TODOS LOS EVENTOS CON EL ROL DEL USUARIO INYECTADO
    public List<EventoDTO> obtenerTodosLosEventosConRol(Long idUsuario) {
        List<Evento> eventos = eventoRepository.findAll();
        
        return eventos.stream().map(evento -> {
            String rol = null; // Por defecto, no inscrito
            if (idUsuario != null) {
                Optional<ParticipanteEvento> participante = participanteEventoRepository.findByUsuarioIdAndEventoId(idUsuario, evento.getId());
                if (participante.isPresent()) {
                    rol = participante.get().getRol().name(); // Devuelve ORGANIZADOR, PARTICIPANTE, etc.
                }
            }
            return EventoDTO.fromEntity(evento, rol);
        }).collect(Collectors.toList());
    }

    // REGLA DE CREACIÓN
    @Transactional
    public Evento crearEvento(Evento evento, Long idUsuario) {
        Evento eventoEnsamblado = eventoFactory.fabricarEventoNuevo(evento);
        eventoEnsamblado.setFechaInicioVotacion(evento.getFechaInicioVotacion());
        eventoEnsamblado.setFechaFinVotacion(evento.getFechaFinVotacion());
        Evento eventoGuardado = eventoRepository.save(eventoEnsamblado);
        
        // Asignamos automáticamente el rol de ORGANIZADOR al creador
        if (idUsuario != null) {
            asignarRolParticipante(eventoGuardado.getId(), idUsuario, Rol.ORGANIZADOR);
        }
        return eventoGuardado;
    }

    // REGLA DE ELIMINACIÓN/CANCELACIÓN
    @Transactional
    public Evento eliminarOCancelarEvento(Long id) {
        Optional<Evento> eventoEncontrado = eventoRepository.findById(id);

        if (eventoEncontrado.isPresent()) {
            Evento evento = eventoEncontrado.get();

            if (evento.getEstado().equals("EN_PROCESO") || evento.getEstado().equals("FINALIZADO")) {
                evento.setEstado("CANCELADO");
                return eventoRepository.save(evento);
            } else {
                eventoRepository.deleteDetalleVotoMulticriterioPorEvento(id);
                eventoRepository.deleteDetalleVotoPorEvento(id);
                eventoRepository.deleteVotosPorEvento(id);
                eventoRepository.deleteGanadoresManualesPorEvento(id);
                eventoRepository.deletePremiosPorEvento(id);
                eventoRepository.deleteVotacionCriteriosPorEvento(id);
                eventoRepository.deleteCriteriosPorEvento(id);
                eventoRepository.deleteVotacionesPorEvento(id);
                eventoRepository.deleteArchivosPorEvento(id);
                eventoRepository.deleteProyectoUsuariosPorEvento(id);
                eventoRepository.deleteNotasParticipantesPorEvento(id);
                eventoRepository.deleteEventoProyectosPorEvento(id);
                eventoRepository.deleteProyectosPorEvento(id);
                eventoRepository.deleteParticipantesPorEvento(id);
                eventoRepository.deleteCategoriasPorEvento(id);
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

    // ASIGNAR ROL POR EMAIL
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
