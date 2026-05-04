package com.votify.backend.services;

import com.votify.backend.models.dto.ComentarioDTO;
import com.votify.backend.repositories.VotoRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.Mockito;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.ArrayList;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

@ExtendWith(MockitoExtension.class)
public class ComentarioPersistenciaTest {

    @Mock
    private VotoRepository votoRepository;

    @InjectMocks
    private ComentarioService comentarioService;

    // PASO 2-3: Comentario guardado debe persistir y ser visible al refrescar el panel
    @Test
    @DisplayName("El comentario guardado debe persistir y recuperarse sin errores")
    public void ut_comentarioDebePersistitirEnBBDDYVisualizarseEnPanel() {
        // 1. DADO: Un proyecto con un comentario guardado
        Long idProyecto = 42L;

        List<Object[]> datosSimulados = new ArrayList<>();
        datosSimulados.add(new Object[]{"Mejor Diseño", "Muy buen trabajo, innovador y bien presentado."});

        Mockito.when(votoRepository.findComentariosByIdProyecto(idProyecto))
               .thenReturn(datosSimulados);

        // 2. CUANDO: El panel se refresca y solicita los comentarios
        List<ComentarioDTO> comentarios = comentarioService.obtenerComentariosPorProyecto(idProyecto);

        // 3. ENTONCES: El comentario está disponible y no hay desincronización
        assertNotNull(comentarios, "La lista no debe ser nula tras refrescar el panel");
        assertEquals(1, comentarios.size(), "Debe haber exactamente 1 comentario persistido");
        assertEquals("Muy buen trabajo, innovador y bien presentado.",
            comentarios.get(0).getComentario(),
            "El comentario guardado debe coincidir exactamente con el recuperado");

        // Verificar que el repositorio fue consultado exactamente una vez
        Mockito.verify(votoRepository, Mockito.times(1))
               .findComentariosByIdProyecto(idProyecto);
    }

    // Verificar que no hay desincronización: si el repositorio devuelve datos, el servicio los procesa todos
    @Test
    @DisplayName("No debe haber desincronización entre frontend y backend al guardar múltiples comentarios")
    public void ut_noDebeHaberDesincronizacionEnGuardadoMultiple() {
        // 1. DADO: Múltiples comentarios de distintos jurados
        Long idProyecto = 42L;

        List<Object[]> datosSimulados = new ArrayList<>();
        datosSimulados.add(new Object[]{"Diseño", "Excelente interfaz de usuario."});
        datosSimulados.add(new Object[]{"Funcionalidad", "Funciona correctamente en todos los casos."});
        datosSimulados.add(new Object[]{"Innovación", "Muy original la propuesta."});

        Mockito.when(votoRepository.findComentariosByIdProyecto(idProyecto))
               .thenReturn(datosSimulados);

        // 2. CUANDO
        List<ComentarioDTO> comentarios = comentarioService.obtenerComentariosPorProyecto(idProyecto);

        // 3. ENTONCES: Todos los comentarios se recuperan sin pérdida
        assertNotNull(comentarios);
        assertEquals(3, comentarios.size(),
            "Todos los comentarios deben ser recuperados sin desincronización");
    }

    // Verificar que comentarios nulos o vacíos no provocan errores en el panel
    @Test
    @DisplayName("Comentarios nulos o vacíos no deben causar errores en el panel de administración")
    public void ut_comentariosNulosNoDebenCausarErroresEnElPanel() {
        // 1. DADO
        Long idProyecto = 99L;

        List<Object[]> datosSimulados = new ArrayList<>();
        datosSimulados.add(new Object[]{"Categoría A", "Comentario válido."});
        datosSimulados.add(new Object[]{"Categoría B", null});    // nulo
        datosSimulados.add(new Object[]{"Categoría C", ""});      // vacío
        datosSimulados.add(new Object[]{"Categoría D", "   "}); // espacios

        Mockito.when(votoRepository.findComentariosByIdProyecto(idProyecto))
               .thenReturn(datosSimulados);

        // 2. CUANDO
        List<ComentarioDTO> comentarios = comentarioService.obtenerComentariosPorProyecto(idProyecto);

        // 3. ENTONCES: Solo el comentario válido aparece, sin excepciones
        assertNotNull(comentarios);
        assertEquals(1, comentarios.size(),
            "Solo debe mostrarse el comentario válido, los nulos/vacíos deben filtrarse");
    }
}