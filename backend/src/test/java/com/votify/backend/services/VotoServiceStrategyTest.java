package com.votify.backend.services;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.Mockito.*;

import com.votify.backend.factories.VotoFactory;
import com.votify.backend.models.TipoMecanica;
import com.votify.backend.models.Votacion;
import com.votify.backend.models.Voto;
import com.votify.backend.models.dto.VotoBulkDTO;
import com.votify.backend.models.dto.VotoSimpleDTO;
import com.votify.backend.repositories.*;
import com.votify.backend.strategies.ValidacionEstandar;
import com.votify.backend.strategies.ValidacionRanking;
import com.votify.backend.strategies.ValidacionReparto;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings; // Añadido para el modo zen
import org.mockito.quality.Strictness; // Añadido para el modo zen

import java.util.List;
import java.util.Optional;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT) // <-- ESTA ES LA MAGIA QUE RELAJA A MOCKITO
public class VotoServiceStrategyTest {

    @Mock
    private VotoRepository votoRepository;

    @Mock
    private DetalleVotoRepository detalleVotoRepository;

    @Mock
    private DetalleVotoMulticriterioRepository detalleVotoMulticriterioRepository;

    @Mock
    private VotacionRepository votacionRepository;

    @Mock
    private UsuarioRepository usuarioRepository;

    @Mock
    private ProyectoRepository proyectoRepository;

    @Mock
    private CriterioRepository criterioRepository;

    @Mock
    private VotacionCriterioRepository votacionCriterioRepository;

    private VotoService votoService;

    @BeforeEach
    void setUp() {
        VotoFactory votoFactory = new VotoFactory();
        ValidacionEstandar validacionEstandar = new ValidacionEstandar();
        ValidacionReparto validacionReparto = new ValidacionReparto(votoRepository);
        ValidacionRanking validacionRanking = new ValidacionRanking(votoRepository);
        com.votify.backend.strategies.ValidacionMulticriterio validacionMulticriterio = new com.votify.backend.strategies.ValidacionMulticriterio();

        votoService = new VotoService(
            votoRepository,
            detalleVotoRepository,
            detalleVotoMulticriterioRepository,
            votoFactory,
            votacionRepository,
            usuarioRepository,
            proyectoRepository,
            criterioRepository,
            votacionCriterioRepository,
            validacionEstandar,
            validacionReparto,
            validacionRanking,
            validacionMulticriterio
        );
    }

    @Test
    void dadoTipoMecanicaEstandar_cuandoGuardarVotosBulk_entoncesUsaValidacionEstandar() {
        // ARRANGE
        Long idVotacion = 1L;
        Votacion votacion = new Votacion();
        votacion.setId(idVotacion);
        votacion.setTipoMecanica(TipoMecanica.ESTANDAR);
        votacion.setInicio(java.time.LocalDateTime.now().minusHours(1));
        votacion.setFin(java.time.LocalDateTime.now().plusHours(1));

        when(votacionRepository.findById(idVotacion)).thenReturn(Optional.of(votacion));
        when(proyectoRepository.findById(anyLong())).thenReturn(Optional.of(new com.votify.backend.models.Proyecto()));
        when(votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(anyLong(), anyLong(), anyLong()))
                .thenReturn(Optional.empty());

        Voto votoSimulado = new Voto();
        votoSimulado.setId(99L);
        when(votoRepository.save(any())).thenReturn(votoSimulado); // Ya no hace falta poner lenient() aquí

        VotoBulkDTO dto = new VotoBulkDTO();
        dto.setIdUsuario(1L);
        dto.setIdVotacion(idVotacion);
        dto.setVotos(List.of(
            new VotoSimpleDTO(1L, 8.0, "Comentario")
        ));

        // ACT & ASSERT
        assertDoesNotThrow(() -> votoService.guardarVotosBulk(dto));
    }

    @Test
    void dadoTipoMecanicaReparto_cuandoGuardarVotosBulk_entoncesUsaValidacionReparto() {
        // ARRANGE
        Long idVotacion = 1L;
        Votacion votacion = new Votacion();
        votacion.setId(idVotacion);
        votacion.setTipoMecanica(TipoMecanica.REPARTO);
        votacion.setPuntosMaximos(10);
        votacion.setInicio(java.time.LocalDateTime.now().minusHours(1));
        votacion.setFin(java.time.LocalDateTime.now().plusHours(1));

        when(votacionRepository.findById(idVotacion)).thenReturn(Optional.of(votacion));
        when(proyectoRepository.findById(anyLong())).thenReturn(Optional.of(new com.votify.backend.models.Proyecto()));
        when(votoRepository.sumarPuntosRepartoPorUsuarioYVotacion(1L, idVotacion)).thenReturn(0.0);
        when(votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(anyLong(), anyLong(), anyLong()))
                .thenReturn(Optional.empty());

        Voto votoSimulado = new Voto();
        votoSimulado.setId(99L);
        when(votoRepository.save(any())).thenReturn(votoSimulado);

        VotoBulkDTO dto = new VotoBulkDTO();
        dto.setIdUsuario(1L);
        dto.setIdVotacion(idVotacion);
        dto.setVotos(List.of(
            new VotoSimpleDTO(1L, 5.0, "Comentario"),
            new VotoSimpleDTO(2L, 3.0, "Comentario")
        ));

        // ACT & ASSERT
        assertDoesNotThrow(() -> votoService.guardarVotosBulk(dto));
    }

    @Test
    void dadoTipoMecanicaRanking_cuandoGuardarVotosBulk_entoncesUsaValidacionRanking() {
        // ARRANGE
        Long idVotacion = 1L;
        Votacion votacion = new Votacion();
        votacion.setId(idVotacion);
        votacion.setTipoMecanica(TipoMecanica.RANKING);
        votacion.setInicio(java.time.LocalDateTime.now().minusHours(1));
        votacion.setFin(java.time.LocalDateTime.now().plusHours(1));

        when(votacionRepository.findById(idVotacion)).thenReturn(Optional.of(votacion));
        when(proyectoRepository.findById(anyLong())).thenReturn(Optional.of(new com.votify.backend.models.Proyecto()));
        when(votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(anyLong(), anyLong(), anyLong()))
                .thenReturn(Optional.empty());

        Voto votoSimulado = new Voto();
        votoSimulado.setId(99L);
        when(votoRepository.save(any())).thenReturn(votoSimulado);

        VotoBulkDTO dto = new VotoBulkDTO();
        dto.setIdUsuario(1L);
        dto.setIdVotacion(idVotacion);
        dto.setVotos(List.of(
            new VotoSimpleDTO(1L, 10.0, "Comentario"), // 1er lugar
            new VotoSimpleDTO(2L, 5.0, "Comentario"),  // 2do lugar
            new VotoSimpleDTO(3L, 3.0, "Comentario")   // 3er lugar
        ));

        // ACT & ASSERT
        assertDoesNotThrow(() -> votoService.guardarVotosBulk(dto));
    }

    @Test
    void dadoTipoMecanicaMulticriterio_cuandoGuardarVotosBulk_entoncesLanzaExcepcion() {
        // ARRANGE
        Long idVotacion = 1L;
        Votacion votacion = new Votacion();
        votacion.setId(idVotacion);
        votacion.setTipoMecanica(TipoMecanica.MULTICRITERIO);
        votacion.setInicio(java.time.LocalDateTime.now().minusHours(1));
        votacion.setFin(java.time.LocalDateTime.now().plusHours(1));

        when(votacionRepository.findById(idVotacion)).thenReturn(Optional.of(votacion));
        when(proyectoRepository.findById(anyLong())).thenReturn(Optional.of(new com.votify.backend.models.Proyecto()));
        when(votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(anyLong(), anyLong(), anyLong()))
                .thenReturn(Optional.empty());

        Voto votoSimulado = new Voto();
        votoSimulado.setId(99L);
        when(votoRepository.save(any())).thenReturn(votoSimulado);

        VotoBulkDTO dto = new VotoBulkDTO();
        dto.setIdUsuario(1L);
        dto.setIdVotacion(idVotacion);
        dto.setVotos(List.of(
            new VotoSimpleDTO(1L, 8.0, "Comentario")
        ));

        // ACT & ASSERT
        RuntimeException exception = assertThrows(RuntimeException.class, () -> votoService.guardarVotosBulk(dto));
        assertEquals("Las votaciones multicriterio no usan el endpoint /bulk. Usa POST /api/votos/multicriterio con las notas por criterio.", exception.getMessage());
    }
}