package com.votify.backend.controllers;

import com.votify.backend.models.dto.ComentarioDTO;
import com.votify.backend.services.ComentarioService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/comentarios")
public class ComentarioController {

    private final ComentarioService comentarioService;

    public ComentarioController(ComentarioService comentarioService) {
        this.comentarioService = comentarioService;
    }

    // Obtener comentarios de un proyecto
    @GetMapping
    public ResponseEntity<List<ComentarioDTO>> obtenerComentarios(
            @RequestParam Long idProyecto) {
        List<ComentarioDTO> comentarios = comentarioService.obtenerComentariosPorProyecto(idProyecto);
        return ResponseEntity.ok(comentarios);
    }

}