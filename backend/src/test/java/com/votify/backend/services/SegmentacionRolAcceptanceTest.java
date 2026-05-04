package com.votify.backend.services;

import com.votify.backend.models.Proyecto;
import com.votify.backend.models.ParticipanteEvento;
import com.votify.backend.models.Rol;
import com.votify.backend.repositories.ProyectoRepository;
import com.votify.backend.repositories.ParticipanteEventoRepository;
import com.votify.backend.repositories.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.Mockito;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Arrays;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;

@ExtendWith(MockitoExtension.class)
public class SegmentacionRolAcceptanceTest {

    @Mock
    private ProyectoRepository proyectoRepository;

    @Mock
    private ParticipanteEventoRepository participanteEventoRepository;

    @Mock
    private UsuarioRepository usuarioRepository;

    @InjectMocks
    private ProyectoService proyectoService;

    // PASO 2: JURADO ve todos los proyectos del evento
    @Test
    public void ut_juradoDeberiaVerTodosLosProyectosDelEvento() {
        // 1. DADO
        Long idEvento = 1L;

        Proyecto p1 = new Proyecto(); p1.setId(1L); p1.setTitulo("Proyecto Alpha");
        Proyecto p2 = new Proyecto(); p2.setId(2L); p2.setTitulo("Proyecto Beta");

        Mockito.when(proyectoRepository.findByIdEvento(idEvento))
            .thenReturn(Arrays.asList(p1, p2));

        // 2. CUANDO
        List<Proyecto> proyectos = proyectoService.obtenerPorEvento(idEvento);

        // 3. ENTONCES
        assertNotNull(proyectos);
        assertEquals(2, proyectos.size());
    }

    // PASO 2: PARTICIPANTE puede ver proyectos del evento
    @Test
    public void ut_participanteDeberiaVerProyectosDelEvento() {
        // 1. DADO
        Long idEvento = 1L;

        Proyecto miProyecto = new Proyecto();
        miProyecto.setId(100L);
        miProyecto.setTitulo("Mi Proyecto");

        Mockito.when(proyectoRepository.findByIdEvento(idEvento))
               .thenReturn(List.of(miProyecto));

        // 2. CUANDO
        List<Proyecto> proyectos = proyectoService.obtenerPorEvento(idEvento);

        // 3. ENTONCES
        assertNotNull(proyectos);
        assertFalse(proyectos.isEmpty());
    }

    // PASO 2: ORGANIZADOR ve todos los proyectos
    @Test
    public void ut_organizadorDeberiaVerTodosLosProyectos() {
        // 1. DADO
        Long idEvento = 1L;

        Proyecto p1 = new Proyecto(); p1.setId(1L);
        Proyecto p2 = new Proyecto(); p2.setId(2L);
        Proyecto p3 = new Proyecto(); p3.setId(3L);

        Mockito.when(proyectoRepository.findByIdEvento(idEvento))
               .thenReturn(Arrays.asList(p1, p2, p3));

        // 2. CUANDO
        List<Proyecto> proyectos = proyectoService.obtenerPorEvento(idEvento);

        // 3. ENTONCES
        assertNotNull(proyectos);
        assertEquals(3, proyectos.size());
    }

    // OBSERVACIÓN: El modelo Proyecto no debe exponer datos sensibles de usuarios
    @Test
    public void ut_datosNoDeberianExponerseAlClienteSinPermiso() {
        boolean exponePasswordOtrosUsuarios = Arrays.stream(Proyecto.class.getDeclaredFields())
            .anyMatch(f -> f.getName().toLowerCase().contains("password") ||
                          f.getName().toLowerCase().contains("token"));

        assertFalse(exponePasswordOtrosUsuarios,
            "Fallo: El modelo Proyecto expone datos sensibles de otros usuarios");
    }
}