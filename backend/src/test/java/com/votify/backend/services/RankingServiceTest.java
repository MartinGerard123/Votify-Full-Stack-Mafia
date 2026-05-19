package com.votify.backend.services;

import static org.mockito.Mockito.*;
import static org.junit.jupiter.api.Assertions.*;

import com.votify.backend.models.TipoMecanica;
import com.votify.backend.models.Votacion;
import com.votify.backend.models.dto.RankingDTO;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.repositories.VotoRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Optional;

@ExtendWith(MockitoExtension.class)
public class RankingServiceTest {

    @Mock
    private VotoRepository votoRepository;

    @Mock
    private VotacionRepository votacionRepository;

    @InjectMocks
    private RankingService rankingService;

    @Test
    @DisplayName("Debe retornar el ranking ordenado por puntuación total de mayor a menor")
    void testCalcularRanking_Exito_Ordenado() {
        Votacion v = new Votacion();
        v.setTipoMecanica(TipoMecanica.REPARTO);
        when(votacionRepository.findById(10L)).thenReturn(Optional.of(v));

        // 1. GIVEN: Datos simulados que ya vienen sumados y ordenados desde el Repositorio
        RankingDTO p1 = new RankingDTO(1L, "Proyecto Oro", 150.0);
        RankingDTO p2 = new RankingDTO(2L, "Proyecto Plata", 100.0);
        RankingDTO p3 = new RankingDTO(3L, "Proyecto Bronce", 50.0);
        
        List<RankingDTO> mockRanking = Arrays.asList(p1, p2, p3);

        when(votoRepository.obtenerRankingSimplificado(10L)).thenReturn(mockRanking);

        // 2. WHEN: El servicio solicita el ranking
        List<RankingDTO> resultado = rankingService.calcularRanking(10L, null);

        // 3. THEN: Verificamos los Criterios de Aceptación
        assertNotNull(resultado, "La lista no debe ser nula");
        assertEquals(3, resultado.size(), "Debe haber 3 proyectos en el ranking");
        
        // Verificación de Suma y Orden
        assertEquals(150.0, resultado.get(0).getPuntuacionTotal(), "El primero debe tener 150 puntos");
        assertEquals(100.0, resultado.get(1).getPuntuacionTotal(), "El segundo debe tener 100 puntos");
        assertEquals(50.0, resultado.get(2).getPuntuacionTotal(), "El tercero debe tener 50 puntos");

        // Verificamos que se llamó al método correcto (el que usa SUM en lugar de COUNT)
        verify(votoRepository, times(1)).obtenerRankingSimplificado(10L);
    }

    @Test
    @DisplayName("Debe retornar una lista vacía si no hay votos registrados")
    void testCalcularRanking_Vacio() {
        Votacion v = new Votacion();
        v.setTipoMecanica(TipoMecanica.REPARTO);
        when(votacionRepository.findById(99L)).thenReturn(Optional.of(v));

        when(votoRepository.obtenerRankingSimplificado(99L)).thenReturn(Collections.emptyList());

        List<RankingDTO> resultado = rankingService.calcularRanking(99L, null);

        assertTrue(resultado.isEmpty(), "El ranking debe estar vacío si no hay votos");
    }
}