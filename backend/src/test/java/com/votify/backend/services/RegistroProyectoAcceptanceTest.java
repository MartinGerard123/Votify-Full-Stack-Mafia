package com.votify.backend.services;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import com.votify.backend.models.Proyecto;
import com.votify.backend.models.Usuario;
import com.votify.backend.repositories.ProyectoRepository;
import com.votify.backend.repositories.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;

@ExtendWith(MockitoExtension.class)
public class RegistroProyectoAcceptanceTest {

    @Mock
    private ProyectoRepository proyectoRepository;

    @Mock
    private UsuarioRepository usuarioRepository;

    @InjectMocks
    private ProyectoService proyectoService;

    @Test
    void escenario1_RegistroExitosoDeProyectoYParticipantes() {
        // ARRANGE (Preparación)
        Long idEvento = 1L;
        
        Proyecto nuevoProyecto = new Proyecto();
        nuevoProyecto.setTitulo("Plataforma AI");
        nuevoProyecto.setDescripcion("Una plataforma basada en IA para eventos");
        nuevoProyecto.setIdEvento(idEvento);

        Usuario p1 = new Usuario();
        p1.setNombre("Ana García");
        p1.setEmail("ana.garcia@example.com");

        Usuario p2 = new Usuario();
        p2.setNombre("Carlos López");
        p2.setEmail("carlos.lopez@example.com");

        // Asumimos que el proyecto tendrá una lista de participantes
        nuevoProyecto.setParticipantes(List.of(p1, p2));

        // Simulamos que al guardar el proyecto en BD, se le asigna un ID
        Proyecto proyectoGuardado = new Proyecto();
        proyectoGuardado.setId(100L);
        proyectoGuardado.setIdEvento(idEvento);

        when(proyectoRepository.save(any(Proyecto.class))).thenReturn(proyectoGuardado);
        when(usuarioRepository.save(any(Usuario.class))).thenReturn(new Usuario());

        // ACT (Acción)
        assertDoesNotThrow(() -> {
            proyectoService.registrarProyectoConParticipantes(nuevoProyecto);
        }, "El sistema debe permitir registrar el proyecto con participantes válidos sin lanzar excepciones");

        // THEN (Verificación)
        // Verificamos que se guardó el proyecto exactamente 1 vez
        verify(proyectoRepository, times(1)).save(nuevoProyecto);
        // Verificamos que se guardaron 2 participantes en la base de datos
        verify(usuarioRepository, times(2)).save(any(Usuario.class));
    }

    @Test
    void escenario2_ElSistemaRechazaParticipantesConCorreosInvalidos() {
        // ARRANGE
        Proyecto nuevoProyecto = new Proyecto();
        nuevoProyecto.setTitulo("App Móvil");
        nuevoProyecto.setDescripcion("App de gestión de votaciones");
        nuevoProyecto.setIdEvento(1L);

        Usuario pInvalido = new Usuario();
        pInvalido.setNombre("Luis");
        pInvalido.setEmail("correo-sin-arroba.com"); // Email inválido intencionalmente

        nuevoProyecto.setParticipantes(List.of(pInvalido));

        // ACT & ASSERT
        assertThrows(IllegalArgumentException.class, () -> {
            proyectoService.registrarProyectoConParticipantes(nuevoProyecto);
        }, "Debe lanzar una excepción al detectar un email inválido");

        // Verificamos que, al fallar la validación, NADA se guarda en la base de datos (Rollback)
        verify(proyectoRepository, never()).save(any(Proyecto.class));
        verify(usuarioRepository, never()).save(any(Usuario.class));
    }
}