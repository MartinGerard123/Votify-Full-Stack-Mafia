package com.votify.backend.controllers;

import com.votify.backend.models.Votacion;
import com.votify.backend.models.VotacionCriterio;
import com.votify.backend.models.dto.AsignarCriterioDTO;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.repositories.VotoRepository;
import com.votify.backend.services.VotacionCriterioService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@CrossOrigin(origins = "*")
@RestController
@RequestMapping("/api/votaciones")
public class VotacionController {

    private final VotacionRepository votacionRepository;
    private final VotacionCriterioService votacionCriterioService;

    @Autowired
    private VotoRepository votoRepository;

    public VotacionController(VotacionRepository votacionRepository,
                               VotacionCriterioService votacionCriterioService) {
        this.votacionRepository      = votacionRepository;
        this.votacionCriterioService = votacionCriterioService;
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

    // OBTENER LOS CRITERIOS DE UNA VOTACIÓN MULTICRITERIO
    @GetMapping("/{idVotacion}/criterios")
    public ResponseEntity<?> obtenerCriterios(@PathVariable Long idVotacion) {
        try {
            List<VotacionCriterio> criterios = votacionCriterioService.obtenerCriteriosPorVotacion(idVotacion);
            return ResponseEntity.ok(criterios);
        } catch (RuntimeException e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(e.getMessage());
        }
    }

    // ASIGNAR CRITERIOS A UNA VOTACIÓN MULTICRITERIO
    @PostMapping("/{idVotacion}/criterios")
    public ResponseEntity<?> asignarCriterios(@PathVariable Long idVotacion,
                                               @RequestBody java.util.List<AsignarCriterioDTO> criterios) {
        try {
            List<VotacionCriterio> guardados = votacionCriterioService.asignarCriterios(idVotacion, criterios);
            return ResponseEntity.status(HttpStatus.CREATED).body(guardados);
        } catch (IllegalArgumentException e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(e.getMessage());
        } catch (RuntimeException e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(e.getMessage());
        }
    }
}