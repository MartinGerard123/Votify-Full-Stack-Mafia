package com.votify.backend.services;

import com.votify.backend.models.*;
import com.votify.backend.models.dto.RankingDTO;
import com.votify.backend.repositories.*;
import com.votify.backend.factories.VotoFactory;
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
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;

@ExtendWith(MockitoExtension.class)
public class VotoServiceTest {

    @Mock
    private VotoRepository votoRepository;

    @Mock
    private DetalleVotoRepository detalleVotoRepository;

    @Mock
    private VotoFactory votoFactory;

    // 🔥 NUEVOS MOCKS NECESARIOS PARA EL "MURO DE SEGURIDAD"
    @Mock
    private VotacionRepository votacionRepository;

    @Mock
    private UsuarioRepository usuarioRepository;

    @InjectMocks
    private VotoService votoService;

    @Test
    public void ut40_deberiaRegistrarElVotoAsignadoAlUsuarioParaAuditoria() {
        // 1. DADO
        Long idJurado = 5L;
        Long idVotacion = 1L;
        Long idProyecto = 10L;
        Double puntuacion = 9.5;
        
        Voto votoEnsamblado = new Voto();
        votoEnsamblado.setIdUsuario(idJurado);
        votoEnsamblado.setIdProyecto(idProyecto);

        // Mock de las entidades de seguridad
        Votacion votacionMock = new Votacion(); // Simulamos una votación activa
        Usuario usuarioMock = new Usuario();   // Simulamos el usuario
        usuarioMock.setId(idJurado);

        Mockito.when(votacionRepository.findById(idVotacion)).thenReturn(Optional.of(votacionMock));
        Mockito.when(usuarioRepository.findById(idJurado)).thenReturn(Optional.of(usuarioMock));
        
        Mockito.when(votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(idJurado, idProyecto, idVotacion))
                .thenReturn(Optional.empty()); 
        
        // 🛠️ CORRECCIÓN AQUÍ: El 4º parámetro debe ser Double.class o un Double exacto
        Mockito.when(votoFactory.fabricarVoto(eq(idJurado), eq(idVotacion), eq(idProyecto), eq(puntuacion), any(String.class)))
                .thenReturn(votoEnsamblado);
               
        Mockito.when(votoRepository.save(any(Voto.class))).thenReturn(votoEnsamblado);

        // 2. CUANDO
        Voto votoGuardado = votoService.emitirVoto(idJurado, idVotacion, idProyecto, 1L, puntuacion, "Excelente trabajo");

        // 3. ENTONCES
        assertNotNull(votoGuardado);
        assertEquals(idJurado, votoGuardado.getIdUsuario());
        Mockito.verify(votoRepository, Mockito.times(1)).save(any(Voto.class));
    }

    @Test
    public void ut40_deberiaDevolverResultadosTotalmenteAnonimos() {
        RankingDTO resultado1 = new RankingDTO(10L, "Proyecto Alpha", 9.5);
        RankingDTO resultado2 = new RankingDTO(15L, "Proyecto Beta", 8.0);
        
        Mockito.when(votoRepository.obtenerRankingSimplificado(1L))
                .thenReturn(Arrays.asList(resultado1, resultado2));

        List<RankingDTO> rankingAnonimo = votoService.obtenerResultadosAnonimos(1L);

        assertNotNull(rankingAnonimo);
        assertEquals(2, rankingAnonimo.size());
        
        // Verificación de integridad de datos
        assertEquals(10L, rankingAnonimo.get(0).getIdProyecto());
        
        // PRUEBA DE ANONIMATO POR REFLECTION
        boolean exponeUsuario = Arrays.stream(RankingDTO.class.getDeclaredFields())
                .anyMatch(field -> field.getName().toLowerCase().contains("usuario") || 
                                   field.getName().toLowerCase().contains("juez"));
                                   
        assertFalse(exponeUsuario, "Fallo UT40: El DTO está filtrando datos privados");
    }
}