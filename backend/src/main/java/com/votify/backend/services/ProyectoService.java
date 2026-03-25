package main.java.com.votify.backend.services;

import com.votify.backend.models.Proyecto;
import com.votify.backend.repositories.ProyectoRepository;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

@Service
public class ProyectoService {

    private final ProyectoRepository proyectoRepository;

    public ProyectoService(ProyectoRepository proyectoRepository) {
        this.proyectoRepository = proyectoRepository;
    }

    // REGISTRAR UN PROYECTO Y ASOCIARLO A UN EVENTO
    public Proyecto crearProyecto(Proyecto proyecto) {
        if (proyecto.getTitulo() == null || proyecto.getTitulo().isBlank()) {
            throw new RuntimeException("El título del proyecto no puede estar vacío");
        }
        if (proyecto.getIdEvento() == null) {
            throw new RuntimeException("El proyecto debe estar asociado a un evento");
        }
        proyecto.setCreadoEn(LocalDateTime.now());
        return proyectoRepository.save(proyecto);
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

    // EDITAR INFORMACIÓN DEL PROYECTO (antes/durante/después)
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