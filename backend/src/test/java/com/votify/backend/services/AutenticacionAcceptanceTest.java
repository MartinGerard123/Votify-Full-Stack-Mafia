package com.votify.backend.services;

import com.votify.backend.facades.AuthFacade;
import com.votify.backend.factories.AuthResponseFactory;
import com.votify.backend.models.Usuario;
import com.votify.backend.models.dto.AuthResponse;
import com.votify.backend.repositories.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.Mockito;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;

@ExtendWith(MockitoExtension.class)
public class AutenticacionAcceptanceTest {

    @Mock
    private UsuarioRepository usuarioRepository;

    @Mock
    private AuthResponseFactory authResponseFactory;

    @InjectMocks
    private AuthFacade authFacade;

    // PASO 1: Registro con correo único → debe crear la cuenta
    @Test
    public void ut_deberiaRegistrarUsuarioConCorreoUnico() {
        // 1. DADO
        String correo = "nuevo@test.com";
        String nombre = "Usuario Test";
        String password = "Password123";

        Mockito.when(usuarioRepository.findByEmail(correo))
               .thenReturn(Optional.empty());
        Mockito.when(usuarioRepository.save(any(Usuario.class)))
               .thenReturn(new Usuario());

        // 2. CUANDO
        authFacade.register(nombre, correo, password);

        // 3. ENTONCES
        Mockito.verify(usuarioRepository, Mockito.times(1)).save(any(Usuario.class));
    }

    // PASO 1 (negativo): Registro con correo ya existente → debe lanzar excepción
    @Test
    public void ut_deberiaRechazarRegistroConCorreoDuplicado() {
        // 1. DADO
        String correo = "existente@test.com";

        Usuario usuarioExistente = new Usuario();
        usuarioExistente.setEmail(correo);

        Mockito.when(usuarioRepository.findByEmail(correo))
               .thenReturn(Optional.of(usuarioExistente));

        // 2. CUANDO & 3. ENTONCES
        RuntimeException ex = assertThrows(RuntimeException.class, () ->
            authFacade.register("Nombre", correo, "Password123")
        );

        assertNotNull(ex.getMessage());
        assertTrue(ex.getMessage().toLowerCase().contains("correo") ||
                   ex.getMessage().toLowerCase().contains("uso"));
        // Verificar que save nunca fue llamado
        Mockito.verify(usuarioRepository, Mockito.never()).save(any(Usuario.class));
    }

    // PASO 2: Login con credenciales correctas → debe generar respuesta con token
    @Test
    public void ut_deberiaAutenticarUsuarioConCredencialesCorrectas() {
        // 1. DADO
        String correo = "usuario@test.com";
        String password = "Password123";

        Usuario usuarioMock = new Usuario();
        usuarioMock.setEmail(correo);
        usuarioMock.setPassword(password);
        usuarioMock.setNombre("Usuario Test");

       AuthResponse responseMock = new AuthResponse("token-test", new java.util.HashMap<>());

        Mockito.when(usuarioRepository.findByEmail(correo))
               .thenReturn(Optional.of(usuarioMock));
        Mockito.when(authResponseFactory.createResponse(any(Usuario.class), any(String.class)))
               .thenReturn(responseMock);

        // 2. CUANDO
        AuthResponse resultado = authFacade.login(correo, password);

        // 3. ENTONCES
        assertNotNull(resultado);
    }

    // PASO 2 (negativo): Login con contraseña incorrecta → mensaje seguro genérico
    @Test
    public void ut_deberiaMostrarMensajeSeguroEnLoginFallido() {
        // 1. DADO
        String correo = "usuario@test.com";
        String passwordCorrecta = "Password123";
        String passwordIncorrecta = "wrongpassword";

        Usuario usuarioMock = new Usuario();
        usuarioMock.setEmail(correo);
        usuarioMock.setPassword(passwordCorrecta);

        Mockito.when(usuarioRepository.findByEmail(correo))
               .thenReturn(Optional.of(usuarioMock));

        // 2. CUANDO & 3. ENTONCES
        RuntimeException ex = assertThrows(RuntimeException.class, () ->
            authFacade.login(correo, passwordIncorrecta)
        );

        // El mensaje debe ser genérico, no revelar si es contraseña o usuario
        assertNotNull(ex.getMessage());
        assertEquals("Credenciales inválidas", ex.getMessage(),
            "Fallo: El mensaje revela información sensible sobre el tipo de error");
    }

    // PASO 2 (negativo): Login con usuario inexistente → mismo mensaje genérico
    @Test
    public void ut_deberiaMostrarMismoMensajeParaUsuarioInexistente() {
        // 1. DADO
        String correoInexistente = "noexiste@test.com";

        Mockito.when(usuarioRepository.findByEmail(correoInexistente))
               .thenReturn(Optional.empty());

        // 2. CUANDO & 3. ENTONCES
        RuntimeException ex = assertThrows(RuntimeException.class, () ->
            authFacade.login(correoInexistente, "cualquierpass")
        );

        // Debe mostrar el mismo mensaje que con contraseña incorrecta (no revelar cuál campo falló)
        assertEquals("Credenciales inválidas", ex.getMessage(),
            "Fallo: El mensaje de usuario inexistente difiere del de contraseña incorrecta");
    }
}