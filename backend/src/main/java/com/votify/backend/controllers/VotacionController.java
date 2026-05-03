package com.votify.backend.controllers;

import java.util.List;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.votify.backend.models.Votacion;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.repositories.VotoRepository;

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

    // EDITAR UNA VOTACIÓN
    @PutMapping("/{id}")
    public ResponseEntity<?> editarVotacion(@PathVariable Long id, @RequestBody Votacion votacionNuevosDatos) {
    return votacionRepository.findById(id).map(votacionExistente -> {
        // Actualizamos los campos manualmente para asegurar que el ID no cambie
        votacionExistente.setNombre(votacionNuevosDatos.getNombre());
        votacionExistente.setIdEvento(votacionNuevosDatos.getIdEvento());
        votacionExistente.setVotacionPopular(votacionNuevosDatos.isVotacionPopular());
        votacionExistente.setVotacionExperta(votacionNuevosDatos.isVotacionExperta());
        votacionExistente.setInicio(votacionNuevosDatos.getInicio());
        votacionExistente.setFin(votacionNuevosDatos.getFin());
        votacionExistente.setEstado(votacionNuevosDatos.getEstado());
        votacionExistente.setTipoMecanica(votacionNuevosDatos.getTipoMecanica());
        votacionExistente.setPuntosMaximos(votacionNuevosDatos.getPuntosMaximos());
        
        Votacion guardada = votacionRepository.save(votacionExistente);
        return ResponseEntity.ok(guardada);
    }).orElseGet(() -> ResponseEntity.status(HttpStatus.NOT_FOUND).build());
}

    @GetMapping("/{idVotacion}/proyectos-votados/usuario/{idUsuario}")
    public ResponseEntity<List<Long>> obtenerProyectosVotados(
            @PathVariable Long idVotacion, 
            @PathVariable Long idUsuario) {
            
        List<Long> proyectosIds = votacionRepository.obtenerProyectosVotadosPorUsuarioYVotacion(idUsuario, idVotacion);
        return ResponseEntity.ok(proyectosIds);
    }
}