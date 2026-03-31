package com.votify.backend.controllers;

import com.votify.backend.models.dto.ComentarioDTO;
import com.votify.backend.services.ComentarioService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestControllerp
@RequestMapping("/api/comentarios")
public class ComentarioController {

    private final ComentarioService comentarioService;

    public ComentarioController(ComentarioService comentarioService) {
        this.comentarioService = comentarioService;
    }

    // OBTENER COMENTARIOS DE UN PROYECTO (GET)
    // Ejemplo: GET /api/comentarios?idProyecto=1
    @GetMapping
    public ResponseEntity<List<ComentarioDTO>> obtenerComentarios(
            @RequestParam Long idProyecto) {
        List<ComentarioDTO> comentarios = comentarioService.obtenerComentariosPorProyecto(idProyecto);
        return ResponseEntity.ok(comentarios);
    }

}