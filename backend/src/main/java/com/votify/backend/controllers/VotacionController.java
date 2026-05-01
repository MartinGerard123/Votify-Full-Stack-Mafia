package com.votify.backend.controllers;

import com.votify.backend.models.Criterio;
import com.votify.backend.models.Votacion;
import com.votify.backend.models.VotacionCriterio;
import com.votify.backend.models.dto.CriterioAsignacionDTO;
import com.votify.backend.models.dto.VotacionCriterioDetalladoDTO;
import com.votify.backend.repositories.CriterioRepository;
import com.votify.backend.repositories.VotacionCriterioRepository;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.repositories.VotoRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

@CrossOrigin(origins = "*")
@RestController
@RequestMapping("/api/votaciones")
public class VotacionController {

    private final VotacionRepository votacionRepository;

    @Autowired
    private VotoRepository votoRepository;

    @Autowired
    private CriterioRepository criterioRepository;

    @Autowired
    private VotacionCriterioRepository votacionCriterioRepository;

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
        votacionCriterioRepository.deleteByIdVotacion(id);
        votacionRepository.deleteById(id);
        return ResponseEntity.noContent().build();
    }

    // OBTENER LOS CRITERIOS CONFIGURADOS PARA UNA VOTACIÓN MULTICRITERIO
    @GetMapping("/{id}/criterios")
    public ResponseEntity<List<VotacionCriterioDetalladoDTO>> obtenerCriterios(@PathVariable Long id) {
        List<VotacionCriterio> lista = votacionCriterioRepository.findByIdVotacion(id);
        List<VotacionCriterioDetalladoDTO> resultado = lista.stream().map(vc -> {
            Criterio criterio = criterioRepository.findById(vc.getIdCriterio())
                    .orElseThrow(() -> new RuntimeException("Criterio no encontrado: " + vc.getIdCriterio()));
            return new VotacionCriterioDetalladoDTO(
                    vc.getId(), vc.getIdCriterio(),
                    criterio.getNombre(), criterio.getValorMin(), criterio.getValorMax(),
                    vc.getPeso()
            );
        }).collect(Collectors.toList());
        return ResponseEntity.ok(resultado);
    }

    // ASIGNAR O REEMPLAZAR LOS CRITERIOS DE UNA VOTACIÓN MULTICRITERIO
    @PostMapping("/{id}/criterios")
    public ResponseEntity<?> asignarCriterios(@PathVariable Long id,
                                               @RequestBody List<CriterioAsignacionDTO> criterios) {
        try {
            // Elimina los criterios previos de esta votación
            votacionCriterioRepository.deleteByIdVotacion(id);

            for (CriterioAsignacionDTO dto : criterios) {
                Long idCriterio = dto.getIdCriterio();

                // Si no tiene ID, es un criterio personalizado: lo crea primero
                if (idCriterio == null) {
                    Criterio nuevo = new Criterio();
                    nuevo.setNombre(dto.getNombre());
                    nuevo.setValorMin(dto.getValorMin() != null ? dto.getValorMin() : 0.0);
                    nuevo.setValorMax(dto.getValorMax() != null ? dto.getValorMax() : 10.0);
                    nuevo.setEsPredefinido(false);
                    nuevo = criterioRepository.save(nuevo);
                    idCriterio = nuevo.getId();
                }

                VotacionCriterio vc = new VotacionCriterio(id, idCriterio, dto.getPeso());
                votacionCriterioRepository.save(vc);
            }

            return ResponseEntity.ok(Map.of("message", "Criterios asignados correctamente"));
        } catch (Exception e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }
}
