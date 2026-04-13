package com.votify.backend.services;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import com.votify.backend.factories.VotoFactory;
import com.votify.backend.models.DetalleVoto;
import com.votify.backend.models.Voto;
import com.votify.backend.models.dto.RankingDTO;
import com.votify.backend.repositories.DetalleVotoRepository;
import com.votify.backend.repositories.VotoRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;
import java.util.Optional;

@ExtendWith(MockitoExtension.class)
public class VotacionMultipleAcceptanceTest {

    @Mock
    private VotoRepository votoRepository;

    @Mock
    private DetalleVotoRepository detalleVotoRepository;

    @Mock
    private VotoFactory votoFactory;

    @InjectMocks
    private VotoService votoService;

    @Test
    void escenario1_UsuarioPuedeVotarMismoProyectoEnDiferentesVotaciones() {
        // ARRANGE
        Long idUsuario = 1L;
        Long idProyecto = 100L;
        Long idVotacionJurado = 10L;
        Long idVotacionPopular = 20L;

        Voto votoSimulado = new Voto();
        votoSimulado.setId(500L);

        // Simulamos que en "Jurado Experto" el usuario no ha votado aún
        when(votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(idUsuario, idProyecto, idVotacionJurado))
                .thenReturn(Optional.empty());
        // Simulamos que en "Voto Popular" el usuario TAMPOCO ha votado aún
        when(votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(idUsuario, idProyecto, idVotacionPopular))
                .thenReturn(Optional.empty());

        when(votoFactory.fabricarVoto(any(), any(), any(), any(), any())).thenReturn(votoSimulado);
        when(votoRepository.save(any(Voto.class))).thenReturn(votoSimulado);
        when(detalleVotoRepository.save(any(DetalleVoto.class))).thenReturn(new DetalleVoto());

        // ACT
        // El usuario emite su voto como Jurado Experto
        assertDoesNotThrow(() -> {
            votoService.emitirVoto(idUsuario, idVotacionJurado, idProyecto, 200L, 8.5, "Buen proyecto");
        }, "No debería fallar al votar en Jurado Experto");

        // El usuario emite su voto como Voto Popular (misma persona, mismo proyecto, distinta votación)
        assertDoesNotThrow(() -> {
            votoService.emitirVoto(idUsuario, idVotacionPopular, idProyecto, 200L, 10.0, "Me encanta");
        }, "No debería considerar como 'voto duplicado' si es en una votación paralela distinta");

        // ASSERT
        // Verificamos que se haya llamado a la base de datos para guardar dos veces (una por categoría)
        verify(votoRepository, times(2)).save(any(Voto.class));
        verify(detalleVotoRepository, times(2)).save(any(DetalleVoto.class));
    }

    @Test
    void escenario2_RankingsSeCalculanDeFormaIndependiente() {
        // ARRANGE
        Long idVotacionJurado = 10L;
        Long idVotacionPopular = 20L;

        List<RankingDTO> rankingJuradoSimulado = List.of(new RankingDTO(100L, "EcoUrban Hub", 50.0));
        List<RankingDTO> rankingPopularSimulado = List.of(new RankingDTO(100L, "EcoUrban Hub", 150.0));

        when(votoRepository.obtenerRankingSimplificado(idVotacionJurado)).thenReturn(rankingJuradoSimulado);
        when(votoRepository.obtenerRankingSimplificado(idVotacionPopular)).thenReturn(rankingPopularSimulado);

        // ACT
        List<RankingDTO> resultadoJurado = votoService.obtenerResultadosAnonimos(idVotacionJurado);
        List<RankingDTO> resultadoPopular = votoService.obtenerResultadosAnonimos(idVotacionPopular);

        // ASSERT
        assertEquals(50.0, resultadoJurado.get(0).getPuntuacionTotal(), "El ranking del Jurado debe reflejar solo sus puntos");
        assertEquals(150.0, resultadoPopular.get(0).getPuntuacionTotal(), "El ranking Popular debe reflejar solo sus puntos");
        assertNotEquals(resultadoJurado.get(0).getPuntuacionTotal(), resultadoPopular.get(0).getPuntuacionTotal());
    }
}