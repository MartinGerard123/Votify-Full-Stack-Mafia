package com.votify.backend.controllers;

import com.votify.backend.models.Votacion;
import com.votify.backend.repositories.VotacionRepository;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@CrossOrigin(origins = "*") // 🔥 Súper importante para Flutter
@RestController
@RequestMapping("/api/votaciones")
public class VotacionController {

    private final VotacionRepository votacionRepository;

    public VotacionController(VotacionRepository votacionRepository) {
        this.votacionRepository = votacionRepository;
    }

    // ESTE ES EL MÉTODO QUE BUSCA EL SEGUNDO DESPLEGABLE
    @GetMapping("/evento/{idEvento}")
    public ResponseEntity<List<Votacion>> listarPorEvento(@PathVariable Long idEvento) {
        List<Votacion> votaciones = votacionRepository.findByIdEvento(idEvento);
        return ResponseEntity.ok(votaciones);
    }
}