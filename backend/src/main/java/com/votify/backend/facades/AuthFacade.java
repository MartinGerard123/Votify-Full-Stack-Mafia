package com.votify.backend.facades;

import com.votify.backend.factories.AuthResponseFactory;
import com.votify.backend.models.Usuario;
import com.votify.backend.models.dto.AuthResponse;
import com.votify.backend.repositories.UsuarioRepository;
import org.springframework.stereotype.Service;

import java.util.UUID;

@Service
public class AuthFacade {

    private final UsuarioRepository usuarioRepository;
    private final AuthResponseFactory authResponseFactory;

    public AuthFacade(UsuarioRepository usuarioRepository, AuthResponseFactory authResponseFactory) {
        this.usuarioRepository = usuarioRepository;
        this.authResponseFactory = authResponseFactory;
    }

    public AuthResponse login(String email, String rawPassword) {
        // 1. Buscar al usuario por email
        Usuario usuario = usuarioRepository.findByEmail(email)
                .orElseThrow(() -> new RuntimeException("Credenciales inválidas"));

        // 2. Verificar la contraseña en texto plano
        if (!rawPassword.equals(usuario.getPassword())) {
            throw new RuntimeException("Credenciales inválidas");
        }

        // 3. Generar un token (Por ahora usamos UUID estandar. Más adelante lo cambiaremos por JWT real)
        String token = UUID.randomUUID().toString();

        // 4. Delegar la creación de la respuesta a nuestra fábrica
        return authResponseFactory.createResponse(usuario, token);
    }

    public void register(String nombre, String email, String rawPassword) {
        // 1. Comprobar si el email ya existe
        if (usuarioRepository.findByEmail(email).isPresent()) {
            throw new RuntimeException("El correo ya está en uso");
        }

        // 2. Crear el nuevo usuario
        Usuario nuevoUsuario = new Usuario();
        nuevoUsuario.setNombre(nombre);
        nuevoUsuario.setEmail(email);
        nuevoUsuario.setPassword(rawPassword); // Guardamos en texto plano

        // 3. Guardar en la base de datos
        usuarioRepository.save(nuevoUsuario);
    }

    public void updateProfile(Long idUsuario, String nombre, String rawPassword, String avatarUrl) {
        // 1. Buscar el usuario actual
        Usuario usuario = usuarioRepository.findById(idUsuario)
                .orElseThrow(() -> new RuntimeException("Usuario no encontrado"));

        // 2. Actualizar datos básicos
        usuario.setNombre(nombre);
        usuario.setAvatarUrl(avatarUrl);

        // 3. Solo actualizar contraseña si se ha proporcionado una nueva
        if (rawPassword != null && !rawPassword.trim().isEmpty()) {
            usuario.setPassword(rawPassword);
        }

        // 4. Guardar cambios
        usuarioRepository.save(usuario);
    }
}