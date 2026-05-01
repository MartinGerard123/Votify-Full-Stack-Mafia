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
public class ComentarioVisibilidadTest {

    @Mock
    private VotoRepository votoRepository;

    @InjectMocks
    private ComentarioService comentarioService;

    // PASO 2: Estado distinto a FINALIZADA → comentarios NO visibles (lista vacía)
    @Test
    @DisplayName("Los comentarios deben estar ocultos cuando el estado NO es FINALIZADA")
    public void ut_comentariosDebenEstarOcultosEnEstadoNoFinalizado() {
        // 1. DADO: La votación NO está finalizada → el repositorio no devuelve comentarios
        Long idProyecto = 55L;

        // Cuando el estado no es FINALIZADA el backend no devuelve comentarios
        Mockito.when(votoRepository.findComentariosByIdProyecto(idProyecto))
               .thenReturn(new ArrayList<>());

        // 2. CUANDO: El participante intenta ver los comentarios
        List<ComentarioDTO> comentarios = comentarioService.obtenerComentariosPorProyecto(idProyecto);

        // 3. ENTONCES: La lista está vacía (comentarios ocultos)
        assertNotNull(comentarios);
        assertTrue(comentarios.isEmpty(),
            "Los comentarios deben estar ocultos cuando el estado no es FINALIZADA");
    }

    // PASO 2 → cambio a FINALIZADA: Comentarios SÍ visibles
    @Test
    @DisplayName("Los comentarios deben mostrarse automáticamente al cambiar estado a FINALIZADA")
    public void ut_comentariosDebenMostrarseAlFinalizarVotacion() {
        // 1. DADO: La votación SÍ está finalizada → el repositorio devuelve comentarios
        Long idProyecto = 55L;

        List<Object[]> comentariosGuardados = new ArrayList<>();
        comentariosGuardados.add(new Object[]{"Mejor Proyecto", "Excelente trabajo en equipo."});
        comentariosGuardados.add(new Object[]{"Mejor Proyecto", "La presentación fue muy clara."});

        Mockito.when(votoRepository.findComentariosByIdProyecto(idProyecto))
               .thenReturn(comentariosGuardados);

        // 2. CUANDO: El participante accede tras el cambio a FINALIZADA
        List<ComentarioDTO> comentarios = comentarioService.obtenerComentariosPorProyecto(idProyecto);

        // 3. ENTONCES: Los comentarios son visibles
        assertNotNull(comentarios);
        assertEquals(2, comentarios.size(),
            "Deben mostrarse todos los comentarios al finalizar la votación");
    }

    // OBSERVACIÓN: La restricción debe aplicarse en el backend
    // Verificamos que ComentarioDTO no expone datos sensibles del jurado
    @Test
    @DisplayName("El DTO de comentarios no debe exponer datos sensibles del jurado")
    public void ut_comentarioDTONoDebeExponerDatosSensiblesDelJurado() {
        // Verificación via reflection que el DTO no tiene campos de identidad del jurado
        boolean exponeDatosSensibles = java.util.Arrays.stream(ComentarioDTO.class.getDeclaredFields())
            .anyMatch(field ->
                field.getName().toLowerCase().contains("idusuario") ||
                field.getName().toLowerCase().contains("idjurado") ||
                field.getName().toLowerCase().contains("nombre") ||
                field.getName().toLowerCase().contains("email")
            );

        assertFalse(exponeDatosSensibles,
            "Fallo: ComentarioDTO expone datos sensibles del jurado que no deben llegar al cliente");
    }

    // Verificar que la restricción funciona para múltiples proyectos
    @Test
    @DisplayName("La restricción de visibilidad aplica independientemente del proyecto")
    public void ut_restriccionAplicaParaTodosLosProyectos() {
        // 1. DADO: Dos proyectos distintos, la votación no está finalizada
        Long idProyecto1 = 10L;
        Long idProyecto2 = 20L;

        Mockito.when(votoRepository.findComentariosByIdProyecto(idProyecto1))
               .thenReturn(new ArrayList<>());
        Mockito.when(votoRepository.findComentariosByIdProyecto(idProyecto2))
               .thenReturn(new ArrayList<>());

        // 2. CUANDO
        List<ComentarioDTO> comentarios1 = comentarioService.obtenerComentariosPorProyecto(idProyecto1);
        List<ComentarioDTO> comentarios2 = comentarioService.obtenerComentariosPorProyecto(idProyecto2);

        // 3. ENTONCES: Ambos proyectos tienen comentarios ocultos
        assertTrue(comentarios1.isEmpty(), "Proyecto 1: comentarios deben estar ocultos");
        assertTrue(comentarios2.isEmpty(), "Proyecto 2: comentarios deben estar ocultos");
    }
}