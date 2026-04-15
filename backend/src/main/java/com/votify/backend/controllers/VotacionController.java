package com.votify.backend.controllers;

import com.votify.backend.models.Votacion;
import com.votify.backend.repositories.VotacionRepository;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@CrossOrigin(origins = "*")
@RestController
@RequestMapping("/api/votaciones")
public class VotacionController {

    private final VotacionRepository votacionRepository;

    public VotacionController(VotacionRepository votacionRepository) {
        this.votacionRepository = votacionRepository;
    }

    // Obtener las votaciones de un evento
    @GetMapping("/evento/{idEvento}")
    public ResponseEntity<List<Votacion>> listarPorEvento(@PathVariable Long idEvento) {
        List<Votacion> votaciones = votacionRepository.findByIdEvento(idEvento);
        return ResponseEntity.ok(votaciones);
    }

    // NUEVO: Crear una nueva votación (Llamado desde Flutter al crear/editar evento)
    @PostMapping
    public ResponseEntity<Votacion> crearVotacion(@RequestBody Votacion nuevaVotacion) {
        // Por defecto, si no mandan estado, lo ponemos en CREADO
        if (nuevaVotacion.getEstado() == null) {
            nuevaVotacion.setEstado("CREADO");
        }
        Votacion guardada = votacionRepository.save(nuevaVotacion);
        return ResponseEntity.ok(guardada);
    }

    // NUEVO: Eliminar una votación (Llamado desde la pestaña de edición en Flutter)
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> eliminarVotacion(@PathVariable Long id) {
        votacionRepository.deleteById(id);
        return ResponseEntity.noContent().build();
    }
}