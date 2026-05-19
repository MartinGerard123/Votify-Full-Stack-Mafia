package com.votify.backend.controllers;

import com.votify.backend.models.dto.RankingPonderadoDTO;
import com.votify.backend.services.RankingPonderadoService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/votaciones")
@CrossOrigin(origins = "*")
public class RankingPonderadoController {

    private final RankingPonderadoService rankingPonderadoService;

    public RankingPonderadoController(RankingPonderadoService rankingPonderadoService) {
        this.rankingPonderadoService = rankingPonderadoService;
    }

    // OBTENER EL RANKING PONDERADO DE UNA VOTACIÓN (GET)
    // Aplica la fórmula: NotaFinal = Σ(NotaCriterio_n × Peso_n / 100)
    // Los resultados llegan ordenados de mayor a menor con posición asignada.
    @GetMapping("/{idVotacion}/ranking-ponderado")
    public ResponseEntity<?> obtenerRankingPonderado(
            @PathVariable Long idVotacion,
            @RequestParam(required = false) String filtro) {
        try {
            List<RankingPonderadoDTO> ranking =
                    rankingPonderadoService.calcularRankingPonderado(idVotacion, filtro);
            return ResponseEntity.ok(ranking);
        } catch (RuntimeException e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(e.getMessage());
        }
    }
}