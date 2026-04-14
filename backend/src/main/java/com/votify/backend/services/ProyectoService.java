package com.votify.backend.services;

import com.votify.backend.models.Proyecto;
import com.votify.backend.models.Usuario;
import com.votify.backend.repositories.EventoRepository;
import com.votify.backend.repositories.ProyectoRepository;
import com.votify.backend.repositories.UsuarioRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

@Service
public class ProyectoService {

    private final ProyectoRepository proyectoRepository;
    private final EventoRepository eventoRepository;
    private final UsuarioRepository usuarioRepository;

    public ProyectoService(ProyectoRepository proyectoRepository,
                           EventoRepository eventoRepository,
                           UsuarioRepository usuarioRepository) {
        this.proyectoRepository = proyectoRepository;
        this.eventoRepository = eventoRepository;
        this.usuarioRepository = usuarioRepository;
    }

    // REGISTRAR UN PROYECTO CON SUS PARTICIPANTES DE GOLPE
    @Transactional
    public Proyecto registrarProyectoConParticipantes(Proyecto proyecto) {
        // 1. Validar los emails de los participantes usando una Expresión Regular (Regex)
        if (proyecto.getParticipantes() != null) {
            String regexEmail = "^[A-Za-z0-9+_.-]+@(.+)$";
            
            for (Usuario participante : proyecto.getParticipantes()) {
                if (participante.getEmail() == null || !participante.getEmail().matches(regexEmail)) {
                    throw new IllegalArgumentException("Email inválido: " + participante.getEmail());
                }
                
                // Como la base de datos exige una contraseña para 'Usuario', generamos una temporal
                if (participante.getPassword() == null) {
                    participante.setPassword("PasswordTemporal123!");
                }
                
                // Guardamos cada participante en la base de datos
                usuarioRepository.save(participante);
            }
        }

        // 2. Guardar el proyecto
        proyecto.setCreadoEn(LocalDateTime.now());
        return proyectoRepository.save(proyecto);
    }

    // REGISTRAR UN PROYECTO Y ASOCIARLO A UN EVENTO
    public Proyecto crearProyecto(Proyecto proyecto) {
        if (proyecto.getTitulo() == null || proyecto.getTitulo().isBlank()) {
            throw new RuntimeException("El título del proyecto no puede estar vacío");
        }
        if (proyecto.getIdEvento() == null) {
            throw new RuntimeException("El proyecto debe estar asociado a un evento");
        }
        // Validar que el evento existe
        if (!eventoRepository.existsById(proyecto.getIdEvento())) {
            throw new RuntimeException("El evento no existe");
        }
        proyecto.setCreadoEn(LocalDateTime.now());
        return proyectoRepository.save(proyecto);
    }

    // AÑADIR PARTICIPANTE A UN PROYECTO
    public Proyecto anyadirParticipante(Long idProyecto, Long idUsuario) {
        Proyecto proyecto = proyectoRepository.findById(idProyecto)
                .orElseThrow(() -> new RuntimeException("Proyecto no encontrado"));
        Usuario usuario = usuarioRepository.findById(idUsuario)
                .orElseThrow(() -> new RuntimeException("Usuario no encontrado"));

        if (!proyecto.getParticipantes().contains(usuario)) {
            proyecto.getParticipantes().add(usuario);
        }
        return proyectoRepository.save(proyecto);
    }

    // OBTENER PARTICIPANTES DE UN PROYECTO
    public List<Usuario> obtenerParticipantes(Long idProyecto) {
        Proyecto proyecto = proyectoRepository.findById(idProyecto)
                .orElseThrow(() -> new RuntimeException("Proyecto no encontrado"));
        return proyecto.getParticipantes();
    }

    // OBTENER TODOS LOS PROYECTOS
    public List<Proyecto> obtenerTodos() {
        return proyectoRepository.findAll();
    }

    // OBTENER UN PROYECTO POR ID
    public Proyecto obtenerPorId(Long id) {
        return proyectoRepository.findById(id)
                .orElseThrow(() -> new RuntimeException("Proyecto no encontrado"));
    }

    // OBTENER PROYECTOS DE UN EVENTO
    public List<Proyecto> obtenerPorEvento(Long idEvento) {
        return proyectoRepository.findByIdEvento(idEvento);
    }

    // EDITAR INFORMACIÓN DEL PROYECTO
    public Proyecto editarProyecto(Long id, Proyecto proyectoActualizado) {
        Optional<Proyecto> encontrado = proyectoRepository.findById(id);
        if (encontrado.isPresent()) {
            Proyecto proyecto = encontrado.get();
            proyecto.setTitulo(proyectoActualizado.getTitulo());
            proyecto.setDescripcion(proyectoActualizado.getDescripcion());
            proyecto.setUrlArchivo(proyectoActualizado.getUrlArchivo());
            return proyectoRepository.save(proyecto);
        }
        throw new RuntimeException("Proyecto no encontrado");
    }

    // ELIMINAR UN PROYECTO
    public void eliminarProyecto(Long id) {
        if (!proyectoRepository.existsById(id)) {
            throw new RuntimeException("Proyecto no encontrado");
        }
        proyectoRepository.deleteById(id);
    }
}