package com.votify.backend.services;

import com.votify.backend.models.Evento;
import com.votify.backend.models.ParticipanteEvento;
import com.votify.backend.models.Rol;
import com.votify.backend.models.Usuario;
import com.votify.backend.repositories.EventoRepository;
import com.votify.backend.repositories.ParticipanteEventoRepository;
import com.votify.backend.repositories.UsuarioRepository;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class ParticipanteEventoService {

    private final ParticipanteEventoRepository participanteEventoRepository;
    private final UsuarioRepository usuarioRepository;
    private final EventoRepository eventoRepository;

    public ParticipanteEventoService(
            ParticipanteEventoRepository participanteEventoRepository,
            UsuarioRepository usuarioRepository,
            EventoRepository eventoRepository) {
        this.participanteEventoRepository = participanteEventoRepository;
        this.usuarioRepository = usuarioRepository;
        this.eventoRepository = eventoRepository;
    }

    // ASOCIAR USUARIO A EVENTO
    public ParticipanteEvento asociarUsuarioAEvento(Long idUsuario, Long idEvento, String rol) {
        Usuario usuario = usuarioRepository.findById(idUsuario)
                .orElseThrow(() -> new RuntimeException("Usuario no encontrado"));
        Evento evento = eventoRepository.findById(idEvento)
                .orElseThrow(() -> new RuntimeException("Evento no encontrado"));

        ParticipanteEvento pe = new ParticipanteEvento();
        pe.setUsuario(usuario);
        pe.setEvento(evento);
        pe.setRol(Rol.valueOf(rol.toUpperCase()));

        return participanteEventoRepository.save(pe);
    }

    // OBTENER PARTICIPANTES DE UN EVENTO
    public List<ParticipanteEvento> obtenerParticipantesPorEvento(Long idEvento) {
        return participanteEventoRepository.findByEventoId(idEvento);
    }
}