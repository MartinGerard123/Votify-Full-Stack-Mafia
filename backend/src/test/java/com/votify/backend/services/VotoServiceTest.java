package com.votify.backend.services;

import com.votify.backend.models.Voto;
import com.votify.backend.models.DetalleVoto;
import com.votify.backend.models.dto.RankingDTO;
import com.votify.backend.repositories.DetalleVotoRepository;
import com.votify.backend.repositories.VotoRepository;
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

@ExtendWith(MockitoExtension.class) // Usamos Mockito para probar la lógica pura sin sufrir con PostgreSQL
public class VotoServiceTest { //clase para testear el backend de la UT40

    @Mock
    private VotoRepository votoRepository;

    @Mock
    private DetalleVotoRepository detalleVotoRepository;

    @Mock
    private VotoFactory votoFactory;

    @InjectMocks
    private VotoService votoService;

    // ======================================================================================
    // UT 40 - PARTE 1: ACCESO Y REGISTRO AUDITABLE
    // "Al guardar el voto, el sistema debe registrar quién votó (para las auditorías)"
    // ======================================================================================
    @Test
    public void ut40_deberiaRegistrarElVotoAsignadoAlUsuarioParaAuditoria() {
        // 1. DADO: Un jurado (ID 5) evaluando un proyecto (ID 10)
        Long idJurado = 5L;
        Long idProyecto = 10L;
        
        // Simulamos que el voto se construye internamente con el ID del usuario
        Voto votoEnsamblado = new Voto();
        votoEnsamblado.setIdUsuario(idJurado); // 🔥 Esto es lo que pide la auditoría
        votoEnsamblado.setIdProyecto(idProyecto);

        Mockito.when(votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(idJurado, idProyecto, 1L))
               .thenReturn(Optional.empty()); // No ha votado antes
        
        Mockito.when(votoFactory.fabricarVoto(eq(idJurado), eq(1L), eq(idProyecto), eq(1L), any(String.class)))
               .thenReturn(votoEnsamblado);
               
        Mockito.when(votoRepository.save(any(Voto.class)))
               .thenReturn(votoEnsamblado); // Al guardar, devolvemos el objeto

        // 2. CUANDO: El juez envía su evaluación (interfaz principal)
        Voto votoGuardado = votoService.emitirVoto(idJurado, 1L, idProyecto, 1L, 9.5, "Excelente trabajo");

        // 3. ENTONCES: Verificamos que el sistema NO perdió la identidad del votante
        assertNotNull(votoGuardado);
        assertEquals(idJurado, votoGuardado.getIdUsuario(), "Fallo UT40: El voto no registró al autor para la auditoría");
        
        // Verificamos que pasó por el repository para guardarse
        Mockito.verify(votoRepository, Mockito.times(1)).save(any(Voto.class));
        Mockito.verify(detalleVotoRepository, Mockito.times(1)).save(any(DetalleVoto.class));
    }

    // ======================================================================================
    // UT 40 - PARTE 2: ANONIMATO EXTERIOR
    // "de cara a los participantes y el exterior, el voto debe ser totalmente anónimo"
    // ======================================================================================
    @Test
    public void ut40_deberiaDevolverResultadosTotalmenteAnonimos() {
        // 1. DADO: Una lista de resultados obtenida de la base de datos
        // Fíjate que el RankingDTO NO tiene campo para el "idUsuario" o "nombreJurado"
        RankingDTO resultado1 = new RankingDTO(10L, "Proyecto Alpha", 9.5);
        RankingDTO resultado2 = new RankingDTO(15L, "Proyecto Beta", 8.0);
        
        Mockito.when(votoRepository.obtenerRankingSimplificado(1L))
               .thenReturn(Arrays.asList(resultado1, resultado2));

        // 2. CUANDO: Alguien de fuera pide los resultados
        List<RankingDTO> rankingAnonimo = votoService.obtenerResultadosAnonimos(1L);

        // 3. ENTONCES: Verificamos que los datos llegan sin rastro de quién votó
        assertNotNull(rankingAnonimo);
        assertEquals(2, rankingAnonimo.size());
        
        RankingDTO primerPuesto = rankingAnonimo.get(0);
        assertEquals(10L, primerPuesto.getIdProyecto()); // ✅ Ahora comparamos el ID (10L) con el ID
        assertEquals(9.5, primerPuesto.getPuntuacionTotal());
        
        // 🔥 LA PRUEBA DE ANONIMATO: Usamos reflection para asegurar que la clase RankingDTO 
        // no expone el ID del usuario ni su nombre por error.
        boolean exponeUsuario = Arrays.stream(RankingDTO.class.getDeclaredFields())
                .anyMatch(field -> field.getName().toLowerCase().contains("usuario") || 
                                   field.getName().toLowerCase().contains("juez"));
                                   
        assertFalse(exponeUsuario, "Fallo UT40: El DTO de salida está filtrando datos del jurado al exterior");
    }
}
