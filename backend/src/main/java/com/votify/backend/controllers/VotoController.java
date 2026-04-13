package com.votify.backend.controllers;

import com.votify.backend.models.Voto;
import com.votify.backend.models.dto.VotoRequestDTO;
import com.votify.backend.services.VotoService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/votos")
@CrossOrigin(origins = "*")
public class VotoController {

    private final VotoService votoService;

    public VotoController(VotoService votoService) {
        this.votoService = votoService;
    }

    // Endpoint que "dispara" la acción de guardar el voto
    @PostMapping
    public ResponseEntity<?> emitirVoto(@RequestBody VotoRequestDTO request) {
        try {
            Voto votoRealizado = votoService.emitirVoto(
                request.getIdUsuario(),
                request.getIdVotacion(),
                request.getIdProyecto(),
                request.getIdParticipante(),
                request.getPuntuacion(),
                request.getComentario()
            );
            return ResponseEntity.ok(votoRealizado);
        } catch (Exception e) {
            return ResponseEntity.badRequest().body(e.getMessage());
        }
    }
}