package com.votify.backend.controllers;

import com.votify.backend.models.Voto;
import com.votify.backend.models.dto.VotoRequestDTO;
import com.votify.backend.models.dto.VotoBulkDTO;
import com.votify.backend.models.dto.VotoMulticriterioRequestDTO;
import com.votify.backend.services.VotoService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/api/votos")
@CrossOrigin(origins = "*")
public class VotoController {

    private final VotoService votoService;

    public VotoController(VotoService votoService) {
        this.votoService = votoService;
    }

    // Para votos individuales (Mecánica Estándar 1-10)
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
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }

    // Votaciones múltiples (Reparto de puntos y Ranking Top 3)
    @PostMapping("/bulk")
    public ResponseEntity<?> enviarVotacionMultiple(@RequestBody VotoBulkDTO dto) {
        try {
            votoService.guardarVotosBulk(dto);
            return ResponseEntity.ok(Map.of("message", "Votación procesada correctamente"));
        } catch (RuntimeException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        } catch (Exception e) {
            return ResponseEntity.internalServerError().body(Map.of("error", "Error inesperado en el servidor"));
        }
    }

    // Voto Multicriterio: envía notas por criterio y el backend calcula el promedio ponderado
    @PostMapping("/multicriterio")
    public ResponseEntity<?> emitirVotoMulticriterio(@RequestBody VotoMulticriterioRequestDTO dto) {
        try {
            votoService.emitirVotoMulticriterio(dto);
            return ResponseEntity.ok(Map.of("message", "Voto multicriterio registrado correctamente"));
        } catch (RuntimeException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        } catch (Exception e) {
            return ResponseEntity.internalServerError().body(Map.of("error", "Error inesperado en el servidor"));
        }
    }
}
