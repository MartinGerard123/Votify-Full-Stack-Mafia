package com.votify.backend.controllers;

import com.votify.backend.models.Criterio;
import com.votify.backend.repositories.CriterioRepository;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/criterios")
@CrossOrigin(origins = "*")
public class CriterioController {

    private final CriterioRepository criterioRepository;

    public CriterioController(CriterioRepository criterioRepository) {
        this.criterioRepository = criterioRepository;
    }

    // Devuelve los criterios predefinidos del sistema para el desplegable
    @GetMapping
    public ResponseEntity<List<Criterio>> listarPredefinidos() {
        return ResponseEntity.ok(criterioRepository.findByEsPredefinidoTrue());
    }

    // Permite crear un criterio personalizado independiente
    @PostMapping
    public ResponseEntity<?> crearCriterio(@RequestBody Criterio criterio) {
        try {
            criterio.setEsPredefinido(false);
            return ResponseEntity.ok(criterioRepository.save(criterio));
        } catch (Exception e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }
}
