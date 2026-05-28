package com.votify.backend.builders;

import com.votify.backend.models.TipoMecanica;
import com.votify.backend.models.Votacion;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.time.LocalDateTime;

import static org.junit.jupiter.api.Assertions.*;

class DirectorVotacionTest {

    private DirectorVotacion director;

    @BeforeEach
    void setUp() {
        director = new DirectorVotacion(new VotacionBuilder());
    }

    @Test
    void testConstruirVotacionEstandar() {
        Votacion datosCrudos = new Votacion();
        datosCrudos.setIdEvento(1L);
        datosCrudos.setNombre("Estandar dirigida");
        datosCrudos.setInicio(LocalDateTime.now().plusHours(1));
        datosCrudos.setFin(LocalDateTime.now().plusDays(2));
        datosCrudos.setTipoMecanica(TipoMecanica.ESTANDAR);
        datosCrudos.setPermiteAutovoto(true);
        datosCrudos.setVotacionPopular(false);
        datosCrudos.setVotacionExperta(false);
        datosCrudos.setEsAnonima(false);
        datosCrudos.setComentariosObligatorios(false);

        Votacion construida = director.construir(datosCrudos);

        assertNotNull(construida);
        assertEquals(1L, construida.getIdEvento());
        assertEquals("Estandar dirigida", construida.getNombre());
        assertEquals(TipoMecanica.ESTANDAR, construida.getTipoMecanica());
        assertTrue(construida.getPermiteAutovoto());
        assertFalse(construida.isVotacionPopular());
        assertEquals("CREADA", construida.getEstado());
    }
    
    @Test
    void testConstruirVotacionMulticriterio() {
        Votacion datosCrudos = new Votacion();
        datosCrudos.setIdEvento(3L);
        datosCrudos.setNombre("Multicriterio dirigida");
        datosCrudos.setInicio(LocalDateTime.now());
        datosCrudos.setFin(LocalDateTime.now().plusDays(2));
        datosCrudos.setTipoMecanica(TipoMecanica.MULTICRITERIO);
        datosCrudos.setPermiteAutovoto(false);
        datosCrudos.setVotacionPopular(true);
        datosCrudos.setVotacionExperta(true);
        datosCrudos.setEsAnonima(true);
        datosCrudos.setComentariosObligatorios(true);
        datosCrudos.setIdCategoria(5L);

        Votacion construida = director.construir(datosCrudos);

        assertNotNull(construida);
        assertEquals(TipoMecanica.MULTICRITERIO, construida.getTipoMecanica());
        assertTrue(construida.isVotacionPopular());
        assertTrue(construida.isVotacionExperta());
        assertTrue(construida.isEsAnonima());
        assertTrue(construida.isComentariosObligatorios());
        assertEquals(5L, construida.getIdCategoria());
    }
}
