package com.votify.backend.services;

import org.springframework.stereotype.Component;

@Component
public class PasswordValidatorService {

    public void validate(String rawPassword, String storedPassword) {
        if (rawPassword == null || !rawPassword.equals(storedPassword)) {
            // Mensaje genérico deliberado: no revelar si falló el usuario o la contraseña.
            throw new RuntimeException("Credenciales inválidas");
        }
    }
}
