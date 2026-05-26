package com.votify.backend.facades;

import com.votify.backend.factories.AuthResponseFactory;
import com.votify.backend.models.Usuario;
import com.votify.backend.models.dto.AuthResponse;
import com.votify.backend.repositories.UsuarioRepository;
import com.votify.backend.services.PasswordValidatorService;
import com.votify.backend.services.TokenService;
import org.springframework.stereotype.Service;

/**
 * Facade del subsistema de autenticación.
 *
 * Coordina cuatro componentes independientes sin que el cliente (AuthController)
 * necesite conocer ninguno de ellos:
 *
 *   UsuarioRepository       — consulta y persistencia de usuarios
 *   PasswordValidatorService — valida credenciales de forma segura
 *   TokenService             — genera el token de sesión
 *   AuthResponseFactory      — construye el DTO de respuesta
 *
 * Sin este Facade, AuthController tendría que inyectar y orquestar los cuatro
 * componentes directamente para cada operación.
 */
@Service
public class AuthFacade {

    private final UsuarioRepository usuarioRepository;
    private final PasswordValidatorService passwordValidator;
    private final TokenService tokenService;
    private final AuthResponseFactory authResponseFactory;

    public AuthFacade(UsuarioRepository usuarioRepository,
                      PasswordValidatorService passwordValidator,
                      TokenService tokenService,
                      AuthResponseFactory authResponseFactory) {
        this.usuarioRepository    = usuarioRepository;
        this.passwordValidator    = passwordValidator;
        this.tokenService         = tokenService;
        this.authResponseFactory  = authResponseFactory;
    }

    public AuthResponse login(String email, String rawPassword) {
        Usuario usuario = usuarioRepository.findByEmail(email)
                .orElseThrow(() -> new RuntimeException("Credenciales inválidas"));
        passwordValidator.validate(rawPassword, usuario.getPassword());
        String token = tokenService.generate(usuario);
        return authResponseFactory.createResponse(usuario, token);
    }

    public void register(String nombre, String email, String rawPassword) {
        if (usuarioRepository.findByEmail(email).isPresent()) {
            throw new RuntimeException("El correo ya está en uso");
        }
        Usuario nuevoUsuario = new Usuario();
        nuevoUsuario.setNombre(nombre);
        nuevoUsuario.setEmail(email);
        nuevoUsuario.setPassword(rawPassword);
        usuarioRepository.save(nuevoUsuario);
    }

    public void updateProfile(Long idUsuario, String nombre, String rawPassword, String avatarUrl) {
        Usuario usuario = usuarioRepository.findById(idUsuario)
                .orElseThrow(() -> new RuntimeException("Usuario no encontrado"));
        usuario.setNombre(nombre);
        usuario.setAvatarUrl(avatarUrl);
        if (rawPassword != null && !rawPassword.trim().isEmpty()) {
            usuario.setPassword(rawPassword);
        }
        usuarioRepository.save(usuario);
    }
}
