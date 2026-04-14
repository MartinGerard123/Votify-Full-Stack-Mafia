    package com.votify.backend.controllers;

    import com.votify.backend.models.dto.RankingDTO;
    import com.votify.backend.services.RankingService;
    import org.springframework.beans.factory.annotation.Autowired;
    import org.springframework.http.ResponseEntity;
    import org.springframework.web.bind.annotation.*;

    import java.util.List;

    @RestController
    @RequestMapping("/api/votaciones")
    @CrossOrigin(origins = "*") // Permite que FlutterFlow (web) consulte este endpoint sin errores de CORS
    public class RankingController {

        @Autowired
        private RankingService rankingService;

        // Cuando FlutterFlow haga un GET a /api/votaciones/1/ranking, entrará por aquí
        @GetMapping("/{idVotacion}/ranking")
        public ResponseEntity<List<RankingDTO>> obtenerRankingDelEvento(@PathVariable Long idVotacion) {
            
            List<RankingDTO> rankingFinal = rankingService.calcularRanking(idVotacion);
            
            // Si todo va bien, devuelve un código HTTP 200 (OK) junto con la lista en formato JSON
            return ResponseEntity.ok(rankingFinal);
        }
    }
    //esto es la clase que queda esperando que el frontend pida cosas..
