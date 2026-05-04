package com.votify.backend.services;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import com.votify.backend.models.Categoria;
import com.votify.backend.models.Premio;
import com.votify.backend.models.Votacion;
import com.votify.backend.models.dto.CategoriaDTO;
import com.votify.backend.repositories.CategoriaRepository;
import com.votify.backend.repositories.PremioRepository;
import com.votify.backend.repositories.VotacionRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;
import java.util.Optional;

@ExtendWith(MockitoExtension.class)
public class CategoriaPremiosAcceptanceTest {

    @Mock
    private CategoriaRepository categoriaRepository;

    @Mock
    private VotacionRepository votacionRepository;

    @Mock
    private PremioRepository premioRepository;

    @InjectMocks
    private CategoriaService categoriaService;

    @InjectMocks
    private PremioService premioService;

    @Test
    void gestionarEstructuraCompeticion_crearCategoriaVincularVotacionYAsignarPremios() {
        // ARRANGE
        // 1. Datos para crear categoría
        CategoriaDTO dto = new CategoriaDTO();
        dto.setNombre("Impacto Social");
        dto.setDescripcion("Proyectos con un alto impacto social y medioambiental.");
        dto.setReglas("Los proyectos deben demostrar beneficio en la comunidad.");

        Categoria categoriaGuardada = new Categoria(dto.getNombre(), dto.getDescripcion(), dto.getReglas());
        categoriaGuardada.setId(1L);

        when(categoriaRepository.save(any(Categoria.class))).thenReturn(categoriaGuardada);
        when(categoriaRepository.existsByNombre(dto.getNombre())).thenReturn(false);

        // 2. Datos de votación para vincular a la categoría
        Long idVotacion = 50L;
        Votacion votacionExistente = new Votacion();
        votacionExistente.setId(idVotacion);
        
        when(votacionRepository.findById(idVotacion)).thenReturn(Optional.of(votacionExistente));
        when(categoriaRepository.existsById(1L)).thenReturn(true);
        when(votacionRepository.save(any(Votacion.class))).thenAnswer(invocation -> invocation.getArgument(0));

        // 3. Datos de premios (Actual implementación vincula premios a votación)
        Premio primerPremio = new Premio("Primer Premio", 1, "2000 USD", idVotacion);
        Premio mencion = new Premio("Mención de Honor", 2, "Certificado", idVotacion);

        when(votacionRepository.existsById(idVotacion)).thenReturn(true);
        when(premioRepository.save(any(Premio.class))).thenAnswer(invocation -> invocation.getArgument(0));
        when(premioRepository.findByIdVotacionOrderByOrdenAsc(idVotacion)).thenReturn(List.of(primerPremio, mencion));

        // ACT
        // Paso 1: Crear una nueva categoría con nombre y reglas
        Categoria categoriaCreada = categoriaService.crearCategoria(dto);

        // Paso 2: Vincular una votación a la categoría creada
        Votacion votacionVinculada = categoriaService.vincularVotacionACategoria(idVotacion, categoriaCreada.getId());

        // Paso 3: Crear y asignar uno o varios premios, indicando orden y cuantía.
        Premio p1 = premioService.crearPremio(primerPremio);
        Premio p2 = premioService.crearPremio(mencion);

        List<Premio> premiosAsignados = premioService.obtenerPorVotacion(votacionVinculada.getId());

        // THEN
        // RESULTADO: Los proyectos se agrupan correctamente y el sistema registra los premios
        assertNotNull(categoriaCreada);
        assertEquals("Impacto Social", categoriaCreada.getNombre());

        assertEquals(categoriaCreada.getId(), votacionVinculada.getIdCategoria(), 
                "La votación debe quedar vinculada a la categoría correspondiente.");

        assertEquals(2, premiosAsignados.size(), "Deben registrarse los premios definidos para esta sección.");
        assertEquals("Primer Premio", premiosAsignados.get(0).getNombre());
        assertEquals("Mención de Honor", premiosAsignados.get(1).getNombre());
        assertEquals("2000 USD", premiosAsignados.get(0).getCuantia());
        assertEquals(1, premiosAsignados.get(0).getOrden());

        verify(categoriaRepository, times(1)).save(any(Categoria.class));
        verify(votacionRepository, times(1)).save(any(Votacion.class));
        verify(premioRepository, times(2)).save(any(Premio.class));
    }
}
