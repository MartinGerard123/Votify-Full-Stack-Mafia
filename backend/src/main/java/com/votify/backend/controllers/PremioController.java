package com.votify.backend.controllers;

import com.votify.backend.models.Premio;
import com.votify.backend.services.PremioService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/premios")
@CrossOrigin(origins = "*")
public class PremioController {

    private final PremioService premioService;

    public PremioController(PremioService premioService) {
        this.premioService = premioService;
    }

    // OBTENER PREMIOS DE UNA VOTACIÓN
    @GetMapping("/votacion/{idVotacion}")
    public ResponseEntity<List<Premio>> obtenerPorVotacion(@PathVariable Long idVotacion) {
        return ResponseEntity.ok(premioService.obtenerPorVotacion(idVotacion));
    }

    // CREAR PREMIO
    @PostMapping
    public ResponseEntity<?> crearPremio(@RequestBody Premio premio) {
        try {
            return ResponseEntity.status(HttpStatus.CREATED).body(premioService.crearPremio(premio));
        } catch (IllegalArgumentException e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(e.getMessage());
        } catch (RuntimeException e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(e.getMessage());
        }
    }

    // ELIMINAR PREMIO
    @DeleteMapping("/{id}")
    public ResponseEntity<?> eliminarPremio(@PathVariable Long id) {
        try {
            premioService.eliminarPremio(id);
            return ResponseEntity.noContent().build();
        } catch (RuntimeException e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(e.getMessage());
        }
    }
}