package com.votify.backend.builders;

import com.votify.backend.models.TipoMecanica;
import com.votify.backend.models.Votacion;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.time.LocalDateTime;

import static org.junit.jupiter.api.Assertions.*;

class VotacionBuilderTest {

    private VotacionBuilder builder;

    @BeforeEach
    void setUp() {
        builder = new VotacionBuilder();
    }

    @Test
    void testBuildVotacionEstandar() {
        LocalDateTime inicio = LocalDateTime.now().plusHours(1);
        LocalDateTime fin = inicio.plusDays(1);

        Votacion votacion = builder
                .conEvento(1L)
                .conNombre("Votación Estandar")
                .estandar()
                .desde(inicio)
                .hasta(fin)
                .permitiendoAutovoto()
                .esPopular()
                .build();

        assertNotNull(votacion);
        assertEquals(1L, votacion.getIdEvento());
        assertEquals("Votación Estandar", votacion.getNombre());
        assertEquals(TipoMecanica.ESTANDAR, votacion.getTipoMecanica());
        assertEquals(inicio, votacion.getInicio());
        assertEquals(fin, votacion.getFin());
        assertTrue(votacion.getPermiteAutovoto());
        assertTrue(votacion.isVotacionPopular());
        assertFalse(votacion.isVotacionExperta());
        assertEquals("CREADA", votacion.getEstado());
    }

    @Test
    void testBuildVotacionReparto() {
        LocalDateTime inicio = LocalDateTime.now();
        LocalDateTime fin = inicio.plusDays(1);

        Votacion votacion = builder
                .conEvento(2L)
                .conNombre("Votación de Reparto")
                .deReparto(100)
                .desde(inicio)
                .hasta(fin)
                .anonima()
                .build();

        assertNotNull(votacion);
        assertEquals(TipoMecanica.REPARTO, votacion.getTipoMecanica());
        assertEquals(100, votacion.getPuntosMaximos());
        assertTrue(votacion.isEsAnonima());
    }

    @Test
    void testBuildFailsWhenMissingRequiredFields() {
        Exception exception = assertThrows(IllegalStateException.class, () -> builder.build());
        assertEquals("La votación debe pertenecer a un evento", exception.getMessage());
        
        builder.conEvento(1L);
        exception = assertThrows(IllegalStateException.class, () -> builder.build());
        assertEquals("La votación debe tener nombre", exception.getMessage());
        
        builder.conNombre("Test");
        exception = assertThrows(IllegalStateException.class, () -> builder.build());
        assertEquals("Debe especificarse el tipo de mecánica", exception.getMessage());
        
        builder.estandar();
        exception = assertThrows(IllegalStateException.class, () -> builder.build());
        assertEquals("La votación debe tener fechas de inicio y fin", exception.getMessage());
        
        LocalDateTime inicio = LocalDateTime.now();
        builder.desde(inicio).hasta(inicio.minusDays(1));
        exception = assertThrows(IllegalStateException.class, () -> builder.build());
        assertEquals("La fecha de inicio debe ser anterior a la de fin", exception.getMessage());
    }
}
