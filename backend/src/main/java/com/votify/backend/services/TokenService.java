package com.votify.backend.services;

import com.votify.backend.models.Usuario;
import org.springframework.stereotype.Component;

import java.util.UUID;

@Component
public class TokenService {

    public String generate(Usuario usuario) {
        // Genera un token de sesión único ligado al usuario.
        // Separado del Facade para poder sustituirlo por JWT sin tocarlo.
        return UUID.randomUUID().toString() + "-" + usuario.getId();
    }
}
