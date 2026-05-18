package com.votify.backend.services;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import com.votify.backend.factories.VotoFactory;
import com.votify.backend.models.Proyecto;
import com.votify.backend.models.Usuario;
import com.votify.backend.models.Votacion;
import com.votify.backend.models.Voto;
import com.votify.backend.repositories.DetalleVotoMulticriterioRepository;
import com.votify.backend.repositories.DetalleVotoRepository;
import com.votify.backend.repositories.ProyectoRepository;
import com.votify.backend.repositories.UsuarioRepository;
import com.votify.backend.repositories.VotacionCriterioRepository;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.repositories.VotoRepository;
import com.votify.backend.repositories.CriterioRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;
import java.util.Optional;

@ExtendWith(MockitoExtension.class)
public class AutovotoAcceptanceTest {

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

    private VotoFactory votoFactory;

    private VotoService votoService;

    @BeforeEach
    void setUp() {
        votoFactory = new VotoFactory();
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
            new com.votify.backend.strategies.ValidacionEstandar(),
            new com.votify.backend.strategies.ValidacionReparto(votoRepository),
            new com.votify.backend.strategies.ValidacionRanking(votoRepository),
            new com.votify.backend.strategies.ValidacionMulticriterio()
        );
    }

    @Test
    void dadoConcursanteAutenticado_cuandoIntentaVotarseYAutovotoDesactivado_entoncesLanzaError() {
        // ARRANGE
        Long idUsuarioLogueado = 1L;
        Long idProyecto = 10L;
        Long idVotacion = 100L;

        Votacion votacion = new Votacion();
        votacion.setId(idVotacion);
        votacion.setPermiteAutovoto(false); // AUTOVOTO DESACTIVADO
        votacion.setInicio(java.time.LocalDateTime.now().minusHours(1));
        votacion.setFin(java.time.LocalDateTime.now().plusHours(1));

        Usuario usuarioLogueado = new Usuario();
        usuarioLogueado.setId(idUsuarioLogueado);

        Proyecto proyecto = new Proyecto();
        proyecto.setId(idProyecto);
        proyecto.setParticipantes(List.of(usuarioLogueado));

        when(votacionRepository.findById(idVotacion)).thenReturn(Optional.of(votacion));
        when(proyectoRepository.findById(idProyecto)).thenReturn(Optional.of(proyecto));

        // ACT & ASSERT
        Exception excepcion = assertThrows(RuntimeException.class, () -> {
            votoService.emitirVoto(idUsuarioLogueado, idVotacion, idProyecto, null, 8.0, "Buen trabajo");
        });

        assertTrue(excepcion.getMessage().contains("No puedes votar por tu propio proyecto"), 
                "El sistema debe lanzar un error indicando que el autovoto no está permitido");
                
        verify(votoRepository, never()).save(any(Voto.class));
    }

    @Test
    void dadoConcursanteAutenticado_cuandoIntentaVotarseYAutovotoActivado_entoncesPermiteVotar() {
        // ARRANGE
        Long idUsuarioLogueado = 1L;
        Long idProyecto = 10L;
        Long idVotacion = 100L;

        Votacion votacion = new Votacion();
        votacion.setId(idVotacion);
        votacion.setPermiteAutovoto(true); // AUTOVOTO ACTIVADO
        votacion.setInicio(java.time.LocalDateTime.now().minusHours(1));
        votacion.setFin(java.time.LocalDateTime.now().plusHours(1));

        Usuario usuarioLogueado = new Usuario();
        usuarioLogueado.setId(idUsuarioLogueado);

        Proyecto proyecto = new Proyecto();
        proyecto.setId(idProyecto);
        proyecto.setParticipantes(List.of(usuarioLogueado));

        Voto votoCreado = new Voto();
        votoCreado.setId(999L);

        when(votacionRepository.findById(idVotacion)).thenReturn(Optional.of(votacion));
        when(usuarioRepository.findById(idUsuarioLogueado)).thenReturn(Optional.of(usuarioLogueado));
        when(votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(idUsuarioLogueado, idProyecto, idVotacion))
                .thenReturn(Optional.empty());
        
        when(votoRepository.save(any(Voto.class))).thenReturn(votoCreado);

        // ACT
        assertDoesNotThrow(() -> {
            votoService.emitirVoto(idUsuarioLogueado, idVotacion, idProyecto, null, 8.0, "Buen trabajo");
        }, "El sistema debe permitir votar cuando el autovoto está activado");

        // THEN
        verify(votoRepository, times(1)).save(any(Voto.class));
    }
}