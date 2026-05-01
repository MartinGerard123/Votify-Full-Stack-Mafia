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

    // OBTENER LAS VOTACIONES DE UN EVENTO
    @GetMapping("/evento/{idEvento}")
    public ResponseEntity<List<Votacion>> listarPorEvento(@PathVariable Long idEvento) {
        List<Votacion> votaciones = votacionRepository.findByIdEvento(idEvento);
        return ResponseEntity.ok(votaciones);
    }

    // OBTENER LOS PUNTOS GASTADOS POR UN USUARIO EN UNA CATEGORÍA DE REPARTO
    @GetMapping("/{idVotacion}/puntos-gastados/usuario/{idUsuario}")
    public ResponseEntity<Double> obtenerPuntosGastados(@PathVariable Long idVotacion, @PathVariable Long idUsuario) {
        Double gastados = votoRepository.sumarPuntosRepartoPorUsuarioYVotacion(idUsuario, idVotacion);
        return ResponseEntity.ok(gastados != null ? gastados : 0.0);
    }

    // CREAR UNA NUEVA VOTACIÓN
    @PostMapping
    public ResponseEntity<Votacion> crearVotacion(@RequestBody Votacion nuevaVotacion) {
        if (nuevaVotacion.getEstado() == null) {
            nuevaVotacion.setEstado("CREADO");
        }
        Votacion guardada = votacionRepository.save(nuevaVotacion);
        return ResponseEntity.ok(guardada);
    }

    // ELIMINAR UNA VOTACIÓN
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> eliminarVotacion(@PathVariable Long id) {
        votacionRepository.deleteById(id);
        return ResponseEntity.noContent().build();
    }

    // ACTUALIZAR PERMISO DE AUTOVOTO DE UNA VOTACIÓN (UT-2)
    @PatchMapping("/{id}/autovoto")
    public ResponseEntity<?> actualizarAutovoto(@PathVariable Long id,
                                                 @RequestParam boolean permite) {
        return votacionRepository.findById(id).map(votacion -> {
            votacion.setPermiteAutovoto(permite);
            votacionRepository.save(votacion);
            return ResponseEntity.ok(votacion);
        }).orElse(ResponseEntity.notFound().build());
    }

    // OBTENER UNA VOTACIÓN POR ID (necesario para leer permiteAutovoto en el frontend)
    @GetMapping("/{id}")
    public ResponseEntity<?> obtenerPorId(@PathVariable Long id) {
        return votacionRepository.findById(id)
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }
}