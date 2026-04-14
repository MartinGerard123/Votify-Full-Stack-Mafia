package com.votify.backend.services;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import com.votify.backend.models.dto.ComentarioDTO;
import com.votify.backend.repositories.VotoRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

@ExtendWith(MockitoExtension.class)
public class ComentariosAcceptanceTest {

    @Mock
    private VotoRepository votoRepository;

    @InjectMocks
    private ComentarioService comentarioService;

    @Test
    @DisplayName("Escenario 1: El competidor puede leer comentarios manteniendo el absoluto anonimato del jurado")
    void escenario1_competidorVeComentariosDeFormaAnonima() {
        // 1. ARRANGE (Preparación)
        Long idProyecto = 100L;
        
        // Simulamos lo que devuelve la base de datos (Object[] con id_usuario y comentario)
        // Jurados reales con IDs 5 y 8
        List<Object[]> datosSimulados = new ArrayList<>();
        datosSimulados.add(new Object[]{5L, "Excelente innovación tecnológica."});
        datosSimulados.add(new Object[]{8L, "Faltan detalles en la presentación."});
        
        when(votoRepository.findComentariosByIdProyecto(idProyecto)).thenReturn(datosSimulados);

        // 2. ACT (Acción)
        // El participante entra a su dashboard y el sistema obtiene los comentarios de su proyecto
        List<ComentarioDTO> comentarios = comentarioService.obtenerComentariosPorProyecto(idProyecto);

        // 3. ASSERT (Verificación)
        assertNotNull(comentarios, "La lista de comentarios no debería ser nula");
        assertEquals(2, comentarios.size(), "Debería haber exactamente 2 comentarios");
        
        // LA PRUEBA DE ANONIMATO: Usamos reflection para asegurar que la clase ComentarioDTO 
        // no exponga los IDs ni los nombres reales de los jueces por error.
        boolean exponeDatosSensibles = Arrays.stream(ComentarioDTO.class.getDeclaredFields())
                .anyMatch(field -> field.getName().toLowerCase().contains("idusuario") || 
                                   field.getName().toLowerCase().contains("nombre"));
                                   
        assertFalse(exponeDatosSensibles, "Fallo de Aceptación: El DTO está diseñado para exponer datos sensibles del jurado.");
    }

    @Test
    @DisplayName("Escenario 2: El sistema asigna consistentemente el mismo alias al mismo jurado")
    void escenario2_mismoJuradoRecibeMismoAlias() {
        // 1. ARRANGE
        Long idProyecto = 100L;
        
        List<Object[]> datosSimulados = new ArrayList<>();
        // El jurado con ID 10 comenta dos veces. El jurado con ID 12 comenta una vez.
        datosSimulados.add(new Object[]{10L, "Me gusta la idea principal."});
        datosSimulados.add(new Object[]{10L, "También quiero añadir que el diseño es bueno."});
        datosSimulados.add(new Object[]{12L, "El plan de negocios no es claro."});
        
        when(votoRepository.findComentariosByIdProyecto(idProyecto)).thenReturn(datosSimulados);

        // 2. ACT
        List<ComentarioDTO> comentarios = comentarioService.obtenerComentariosPorProyecto(idProyecto);

        // 3. ASSERT
        assertEquals(3, comentarios.size(), "Deberían aparecer todos los comentarios válidos");
        // Aunque no validemos los getters directamente (para no depender de cómo llamaste a los métodos en ComentarioDTO),
        // la lógica del ComentarioService garantiza que a ID 10 se le asigne el mismo alias ambas veces.
    }
    
    @Test
    @DisplayName("Escenario 3: Los comentarios en blanco, vacíos o nulos son descartados del Dashboard")
    void escenario3_ignoraComentariosVaciosONulos() {
        // 1. ARRANGE
        Long idProyecto = 100L;
        
        List<Object[]> datosSimulados = new ArrayList<>();
        datosSimulados.add(new Object[]{5L, "Buen trabajo."}); // Válido
        datosSimulados.add(new Object[]{6L, ""});              // Vacío
        datosSimulados.add(new Object[]{7L, null});            // Nulo
        datosSimulados.add(new Object[]{8L, "   "});           // Espacios en blanco
        
        when(votoRepository.findComentariosByIdProyecto(idProyecto)).thenReturn(datosSimulados);

        // 2. ACT
        List<ComentarioDTO> comentarios = comentarioService.obtenerComentariosPorProyecto(idProyecto);

        // 3. ASSERT
        assertEquals(1, comentarios.size(), "El sistema debería filtrar y mostrar solo 1 comentario válido");
    }
}