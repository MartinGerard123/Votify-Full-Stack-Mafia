package com.votify.backend.facades;

import com.votify.backend.factories.AuthResponseFactory;
import com.votify.backend.models.Usuario;
import com.votify.backend.models.dto.AuthResponse;
import com.votify.backend.repositories.UsuarioRepository;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import java.util.UUID;

@Service
public class AuthFacade {

    private final UsuarioRepository usuarioRepository;
    private final PasswordEncoder passwordEncoder;
    private final AuthResponseFactory authResponseFactory;

    public AuthFacade(UsuarioRepository usuarioRepository, PasswordEncoder passwordEncoder, AuthResponseFactory authResponseFactory) {
        this.usuarioRepository = usuarioRepository;
        this.passwordEncoder = passwordEncoder;
        this.authResponseFactory = authResponseFactory;
    }

    public AuthResponse login(String email, String rawPassword) {
        // 1. Buscar al usuario por email
        Usuario usuario = usuarioRepository.findByEmail(email)
                .orElseThrow(() -> new RuntimeException("Credenciales inválidas"));

        // 2. Verificar la contraseña en texto plano (Versión simplificada)
        if (!rawPassword.equals(usuario.getPassword())) {
            throw new RuntimeException("Credenciales inválidas");
        }

        // 3. Generar un token (Por ahora usamos UUID estandar. Más adelante lo cambiaremos por JWT real)
        String token = UUID.randomUUID().toString();

        // 4. Delegar la creación de la respuesta a nuestra fábrica
        return authResponseFactory.createResponse(usuario, token);
    }
}