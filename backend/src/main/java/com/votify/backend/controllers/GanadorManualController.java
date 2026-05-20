package com.votify.backend.controllers;

import com.votify.backend.models.dto.AsignarGanadorDTO;
import com.votify.backend.models.dto.GanadorManualDTO;
import com.votify.backend.services.GanadorManualService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/votaciones")
@CrossOrigin(origins = "*")
public class GanadorManualController {

    private final GanadorManualService ganadorManualService;

    public GanadorManualController(GanadorManualService ganadorManualService) {
        this.ganadorManualService = ganadorManualService;
    }

    // GET /api/votaciones/{id}/ganadores-manuales
    @GetMapping("/{id}/ganadores-manuales")
    public ResponseEntity<List<GanadorManualDTO>> obtenerGanadores(@PathVariable Long id) {
        return ResponseEntity.ok(ganadorManualService.obtenerGanadores(id));
    }

    // POST /api/votaciones/{id}/ganadores-manuales
    @PostMapping("/{id}/ganadores-manuales")
    public ResponseEntity<GanadorManualDTO> asignarGanador(
            @PathVariable Long id,
            @RequestBody AsignarGanadorDTO dto) {
        try {
            GanadorManualDTO resultado = ganadorManualService.asignarGanador(id, dto);
            return ResponseEntity.ok(resultado);
        } catch (Exception e) {
            return ResponseEntity.badRequest().build();
        }
    }

    // DELETE /api/votaciones/ganadores-manuales/{idGanador}
    @DeleteMapping("/ganadores-manuales/{idGanador}")
    public ResponseEntity<?> eliminarGanador(@PathVariable Long idGanador) {
        try {
            ganadorManualService.eliminarGanador(idGanador);
            return ResponseEntity.ok(Map.of("message", "Ganador eliminado correctamente"));
        } catch (Exception e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }

    // DELETE /api/votaciones/{id}/ganadores-manuales (revertir a automatico)
    @DeleteMapping("/{id}/ganadores-manuales")
    public ResponseEntity<?> revertirAAutomatico(@PathVariable Long id) {
        try {
            ganadorManualService.revertirAAutomatico(id);
            return ResponseEntity.ok(Map.of("message", "Revertido al ranking automatico"));
        } catch (Exception e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }

    // GET /api/votaciones/{id}/tiene-ganadores-manuales
    @GetMapping("/{id}/tiene-ganadores-manuales")
    public ResponseEntity<Map<String, Boolean>> tieneGanadoresManuales(@PathVariable Long id) {
        boolean tiene = ganadorManualService.tieneGanadoresManales(id);
        return ResponseEntity.ok(Map.of("tieneGanadoresManuales", tiene));
    }
}