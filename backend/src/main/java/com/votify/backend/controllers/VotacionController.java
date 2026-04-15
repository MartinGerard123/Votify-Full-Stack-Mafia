package com.votify.backend.controllers;

import com.votify.backend.models.Votacion;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.repositories.VotoRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@CrossOrigin(origins = "*")
@RestController
@RequestMapping("/api/votaciones")
public class VotacionController {

    private final VotacionRepository votacionRepository;

    @Autowired
    private VotoRepository votoRepository;

    public VotacionController(VotacionRepository votacionRepository) {
        this.votacionRepository = votacionRepository;
    }

    // Obtener las votaciones de un evento
    @GetMapping("/evento/{idEvento}")
    public ResponseEntity<List<Votacion>> listarPorEvento(@PathVariable Long idEvento) {
        List<Votacion> votaciones = votacionRepository.findByIdEvento(idEvento);
        return ResponseEntity.ok(votaciones);
    }

    // NUEVO: Obtener los puntos ya gastados por un usuario en una categoría de Reparto
    @GetMapping("/{idVotacion}/puntos-gastados/usuario/{idUsuario}")
    public ResponseEntity<Double> obtenerPuntosGastados(@PathVariable Long idVotacion, @PathVariable Long idUsuario) {
        Double gastados = votoRepository.sumarPuntosRepartoPorUsuarioYVotacion(idUsuario, idVotacion);
        return ResponseEntity.ok(gastados != null ? gastados : 0.0);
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