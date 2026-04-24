package com.votify.backend.controllers;

import com.votify.backend.facades.AuthFacade;
import com.votify.backend.models.dto.UpdateProfileRequest;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/api/usuarios")
@CrossOrigin(origins = "*")
public class UsuarioController {

    private final AuthFacade authFacade;

    public UsuarioController(AuthFacade authFacade) {
        this.authFacade = authFacade;
    }

    @PutMapping("/{id}")
    public ResponseEntity<?> updateProfile(@PathVariable Long id, @RequestBody UpdateProfileRequest request) {
        try {
            authFacade.updateProfile(id, request.getNombre(), request.getPassword(), request.getAvatarUrl());
            return ResponseEntity.ok(Map.of("message", "Perfil actualizado con éxito"));
        } catch (RuntimeException e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(Map.of("error", e.getMessage()));
        }
    }
}