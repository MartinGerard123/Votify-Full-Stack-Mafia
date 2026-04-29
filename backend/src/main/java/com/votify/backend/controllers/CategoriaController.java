package com.votify.backend.controllers;

import com.votify.backend.models.Categoria;
import com.votify.backend.models.Votacion;
import com.votify.backend.models.dto.CategoriaDTO;
import com.votify.backend.services.CategoriaService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/categorias")
@CrossOrigin(origins = "*")
public class CategoriaController {

    private final CategoriaService categoriaService;

    public CategoriaController(CategoriaService categoriaService) {
        this.categoriaService = categoriaService;
    }

    // CREAR CATEGORÍA CON PREMIOS (POST)
    @PostMapping
    public ResponseEntity<?> crearCategoria(@RequestBody CategoriaDTO dto) {
        try {
            Categoria creada = categoriaService.crearCategoria(dto);
            return ResponseEntity.status(HttpStatus.CREATED).body(creada);
        } catch (IllegalArgumentException e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(e.getMessage());
        }
    }

    // OBTENER TODAS LAS CATEGORÍAS (GET)
    @GetMapping
    public ResponseEntity<List<Categoria>> obtenerTodas() {
        return ResponseEntity.ok(categoriaService.obtenerTodas());
    }

    // OBTENER UNA CATEGORÍA POR ID (GET)
    @GetMapping("/{id}")
    public ResponseEntity<?> obtenerPorId(@PathVariable Long id) {
        try {
            return ResponseEntity.ok(categoriaService.obtenerPorId(id));
        } catch (RuntimeException e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(e.getMessage());
        }
    }

    // VINCULAR UNA VOTACIÓN A UNA CATEGORÍA (PUT)
    @PutMapping("/{idCategoria}/votaciones/{idVotacion}")
    public ResponseEntity<?> vincularVotacion(@PathVariable Long idCategoria,
                                               @PathVariable Long idVotacion) {
        try {
            Votacion votacion = categoriaService.vincularVotacionACategoria(idVotacion, idCategoria);
            return ResponseEntity.ok(votacion);
        } catch (RuntimeException e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(e.getMessage());
        }
    }

    // ELIMINAR CATEGORÍA (DELETE)
    @DeleteMapping("/{id}")
    public ResponseEntity<?> eliminarCategoria(@PathVariable Long id) {
        try {
            categoriaService.eliminarCategoria(id);
            return ResponseEntity.noContent().build();
        } catch (RuntimeException e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(e.getMessage());
        }
    }
}