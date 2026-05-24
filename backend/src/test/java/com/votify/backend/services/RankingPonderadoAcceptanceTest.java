package com.votify.backend.services;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import com.votify.backend.models.Criterio;
import com.votify.backend.models.Proyecto;
import com.votify.backend.models.TipoMecanica;
import com.votify.backend.models.Votacion;
import com.votify.backend.models.VotacionCriterio;
import com.votify.backend.models.dto.RankingPonderadoDTO;
import com.votify.backend.repositories.DetalleVotoMulticriterioRepository;
import com.votify.backend.repositories.ProyectoRepository;
import com.votify.backend.repositories.VotacionCriterioRepository;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.repositories.VotoRepository;
import com.votify.backend.strategies.RankingBasicoStrategy;
import com.votify.backend.strategies.RankingMulticriterioStrategy;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;
import java.util.Optional;

@ExtendWith(MockitoExtension.class)
public class RankingPonderadoAcceptanceTest {

    @Mock
    private VotoRepository votoRepository;

    @Mock
    private VotacionRepository votacionRepository;

    @Mock
    private VotacionCriterioRepository criterioRepository;

    @Mock
    private DetalleVotoMulticriterioRepository detalleMulticriterioRepo;

    @Mock
    private ProyectoRepository proyectoRepository;

    private RankingPonderadoService rankingPonderadoService;

    @org.junit.jupiter.api.BeforeEach
    void setUp() {
        RankingMulticriterioStrategy rankingMulticriterio = new RankingMulticriterioStrategy(
            criterioRepository, detalleMulticriterioRepo, proyectoRepository
        );
        RankingBasicoStrategy rankingBasico = new RankingBasicoStrategy(votoRepository);
        rankingPonderadoService = new RankingPonderadoService(votacionRepository, rankingBasico, rankingMulticriterio);
    }

    @Test
    void dadoVotacionMulticriterio_cuandoCalcularRanking_entoncesOrdenaPorNotaPonderada() {
        // ARRANGE (Preparación)
        Long idVotacion = 1L;

        // 1. Configurar votación con baremos (Tipo: MULTICRITERIO)
        Votacion votacion = new Votacion();
        votacion.setId(idVotacion);
        votacion.setTipoMecanica(TipoMecanica.MULTICRITERIO);
        when(votacionRepository.findById(idVotacion)).thenReturn(Optional.of(votacion));

        // 2. Configurar el baremo y sus pesos
        Criterio c1 = new Criterio();
        c1.setNombre("Innovación Tecnológica");
        VotacionCriterio vc1 = new VotacionCriterio(idVotacion, 101L, 60.0); // 60% peso
        vc1.setCriterio(c1);

        Criterio c2 = new Criterio();
        c2.setNombre("Impacto Social");
        VotacionCriterio vc2 = new VotacionCriterio(idVotacion, 102L, 40.0); // 40% peso
        vc2.setCriterio(c2);

        when(criterioRepository.findByIdVotacion(idVotacion)).thenReturn(List.of(vc1, vc2));

        // 3. Configurar los proyectos que han recibido votos
        Long idProyectoA = 10L; // Proyecto con notas: 8.0 y 6.0
        Long idProyectoB = 20L; // Proyecto con notas: 9.0 y 9.0

        when(detalleMulticriterioRepo.findProyectosConVotosMulticriterio(idVotacion))
                .thenReturn(List.of(idProyectoA, idProyectoB));

        Proyecto proyectoA = new Proyecto();
        proyectoA.setId(idProyectoA);
        proyectoA.setTitulo("Plataforma Educativa AI");

        Proyecto proyectoB = new Proyecto();
        proyectoB.setId(idProyectoB);
        proyectoB.setTitulo("App de Reciclaje Local");

        when(proyectoRepository.findById(idProyectoA)).thenReturn(Optional.of(proyectoA));
        when(proyectoRepository.findById(idProyectoB)).thenReturn(Optional.of(proyectoB));

        // 4. Configurar las notas medias recuperadas para cada criterio
        // Proyecto A:
        // Innovación (60%): Nota 8.0 => Aportación: 8.0 * 0.60 = 4.8
        // Impacto (40%):    Nota 6.0 => Aportación: 6.0 * 0.40 = 2.4
        // Nota Final: 4.8 + 2.4 = 7.2
        when(detalleMulticriterioRepo.promedioNotaPorProyectoYCriterio(idProyectoA, idVotacion, 101L)).thenReturn(8.0);
        when(detalleMulticriterioRepo.promedioNotaPorProyectoYCriterio(idProyectoA, idVotacion, 102L)).thenReturn(6.0);

        // Proyecto B:
        // Innovación (60%): Nota 9.0 => Aportación: 9.0 * 0.60 = 5.4
        // Impacto (40%):    Nota 9.0 => Aportación: 9.0 * 0.40 = 3.6
        // Nota Final: 5.4 + 3.6 = 9.0
        when(detalleMulticriterioRepo.promedioNotaPorProyectoYCriterio(idProyectoB, idVotacion, 101L)).thenReturn(9.0);
        when(detalleMulticriterioRepo.promedioNotaPorProyectoYCriterio(idProyectoB, idVotacion, 102L)).thenReturn(9.0);

        // ACT (Ejecución)
        List<RankingPonderadoDTO> ranking = rankingPonderadoService.calcularRankingPonderado(idVotacion, null);

        // ASSERT (Verificación)
        assertNotNull(ranking);
        assertEquals(2, ranking.size(), "Debe haber 2 proyectos en el ranking automático");

        // RESULTADO: El Proyecto B debe estar primero por su mayor nota ponderada
        RankingPonderadoDTO primero = ranking.get(0);
        assertEquals(idProyectoB, primero.getIdProyecto());
        assertEquals("App de Reciclaje Local", primero.getTituloProyecto());
        assertEquals(9.0, primero.getNotaFinalPonderada(), 0.01);
        assertEquals(1, primero.getPosicion());

        RankingPonderadoDTO segundo = ranking.get(1);
        assertEquals(idProyectoA, segundo.getIdProyecto());
        assertEquals("Plataforma Educativa AI", segundo.getTituloProyecto());
        assertEquals(7.2, segundo.getNotaFinalPonderada(), 0.01);
        assertEquals(2, segundo.getPosicion());

        // Verificamos que el desglose de pesos aplicado es correcto para la posición del ganador
        List<RankingPonderadoDTO.DesgloseCriterioDTO> desgloseGanador = primero.getDesglose();
        assertNotNull(desgloseGanador);
        assertEquals(2, desgloseGanador.size(), "Debe desglosar los dos criterios evaluados");
        
        // Criterio Innovación
        assertEquals("Innovación Tecnológica", desgloseGanador.get(0).getNombreCriterio());
        assertEquals(9.0, desgloseGanador.get(0).getNotaMedia(), 0.01);
        assertEquals(60.0, desgloseGanador.get(0).getPeso(), 0.01);
        assertEquals(5.4, desgloseGanador.get(0).getAportacion(), 0.01);

        // Criterio Impacto
        assertEquals("Impacto Social", desgloseGanador.get(1).getNombreCriterio());
        assertEquals(9.0, desgloseGanador.get(1).getNotaMedia(), 0.01);
        assertEquals(40.0, desgloseGanador.get(1).getPeso(), 0.01);
        assertEquals(3.6, desgloseGanador.get(1).getAportacion(), 0.01);
    }
}