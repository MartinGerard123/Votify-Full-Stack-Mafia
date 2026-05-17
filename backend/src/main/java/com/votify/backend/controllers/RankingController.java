    package com.votify.backend.controllers;

    import com.votify.backend.models.dto.RankingDTO;
    import com.votify.backend.models.dto.ProgresoVotacionDTO;
    import com.votify.backend.services.RankingService;
    import org.springframework.beans.factory.annotation.Autowired;
    import org.springframework.http.ResponseEntity;
    import org.springframework.web.bind.annotation.*;

    import java.util.List;
import java.util.Map;

    @RestController
    @RequestMapping("/api/votaciones")
    @CrossOrigin(origins = "*") 
    public class RankingController {

        @Autowired
        private RankingService rankingService;

        @GetMapping("/{idVotacion}/ranking")
        public ResponseEntity<List<RankingDTO>> obtenerRankingDelEvento(
                @PathVariable Long idVotacion,
                @RequestParam(required = false) String filtro) {
            
            List<RankingDTO> rankingFinal = rankingService.calcularRanking(idVotacion, filtro);
            
            return ResponseEntity.ok(rankingFinal);
        }

        @GetMapping("/{idVotacion}/progreso")
        public ResponseEntity<ProgresoVotacionDTO> obtenerProgresoVotacion(@PathVariable Long idVotacion) {
            return ResponseEntity.ok(rankingService.obtenerProgresoVotacion(idVotacion));
        }
    }