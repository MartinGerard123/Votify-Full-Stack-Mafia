package com.votify.backend.services;

import com.votify.backend.models.Votacion;
import com.votify.backend.repositories.VotacionRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.Mockito;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDateTime;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;

@ExtendWith(MockitoExtension.class)
public class ControlVotacionAcceptanceTest {

    @Mock
    private VotacionRepository votacionRepository;

    @InjectMocks
    private VotacionService votacionService;

    // PASO 1: Pausar votacion ACTIVA → debe cambiar estado a PAUSADA
    @Test
    @DisplayName("Pausar votacion activa debe cambiar su estado a PAUSADA")
    public void ut_pausarVotacionActivaDebePonerEstadoPausada() {
        // 1. DADO
        Long idVotacion = 1L;
        Votacion votacion = new Votacion();
        votacion.setInicio(LocalDateTime.now().minusHours(1));
        votacion.setFin(LocalDateTime.now().plusHours(2));
        votacion.setEstado(null); // Estado calculado dinamicamente como ACTIVA

        Mockito.when(votacionRepository.findById(idVotacion))
               .thenReturn(Optional.of(votacion));
        Mockito.when(votacionRepository.save(any(Votacion.class)))
               .thenAnswer(inv -> inv.getArgument(0));

        // 2. CUANDO
        Votacion resultado = votacionService.pausarVotacion(idVotacion);

        // 3. ENTONCES
        assertNotNull(resultado);
        assertEquals("PAUSADA", resultado.getEstado(),
            "El estado debe cambiar a PAUSADA al pausar una votacion activa");
        assertNotNull(resultado.getFechaPausa(),
            "Debe registrarse la fecha de pausa");
        Mockito.verify(votacionRepository, Mockito.times(1)).save(any(Votacion.class));
    }

    // PASO 2: Reanudar votacion PAUSADA → debe cambiar estado a ACTIVA y compensar tiempo
    @Test
    @DisplayName("Reanudar votacion pausada debe restaurar el estado y compensar el tiempo pausado")
    public void ut_reanudarVotacionPausadaDebeRestaurarEstado() {
        // 1. DADO
        Long idVotacion = 2L;
        LocalDateTime finOriginal = LocalDateTime.now().plusHours(1);

        Votacion votacion = new Votacion();
        votacion.setEstado("PAUSADA");
        votacion.setFechaPausa(LocalDateTime.now().minusMinutes(10));
        votacion.setFin(finOriginal);

        Mockito.when(votacionRepository.findById(idVotacion))
               .thenReturn(Optional.of(votacion));
        Mockito.when(votacionRepository.save(any(Votacion.class)))
               .thenAnswer(inv -> inv.getArgument(0));

        // 2. CUANDO
        Votacion resultado = votacionService.reanudarVotacion(idVotacion);

        // 3. ENTONCES
        assertNotNull(resultado);
        assertEquals("ACTIVA", resultado.getEstado(),
            "El estado debe volver a ACTIVA al reanudar");
        assertNull(resultado.getFechaPausa(),
            "La fecha de pausa debe limpiarse al reanudar");
        assertTrue(resultado.getFin().isAfter(finOriginal),
            "La fecha de fin debe haberse extendido para compensar el tiempo pausado");
    }

    // PASO 3: Forzar finalizacion → debe cambiar estado a FINALIZADA y ajustar fecha fin
    @Test
    @DisplayName("Forzar finalizacion debe poner estado FINALIZADA y ajustar la fecha de fin")
    public void ut_finalizarVotacionDebePonerEstadoFinalizadaYAjustarFecha() {
        // 1. DADO
        Long idVotacion = 3L;
        Votacion votacion = new Votacion();
        votacion.setInicio(LocalDateTime.now().minusHours(1));
        votacion.setFin(LocalDateTime.now().plusHours(5));
        votacion.setEstado(null); // ACTIVA

        Mockito.when(votacionRepository.findById(idVotacion))
               .thenReturn(Optional.of(votacion));
        Mockito.when(votacionRepository.save(any(Votacion.class)))
               .thenAnswer(inv -> inv.getArgument(0));

        // 2. CUANDO
        Votacion resultado = votacionService.finalizarVotacion(idVotacion);

        // 3. ENTONCES
        assertNotNull(resultado);
        assertEquals("FINALIZADA", resultado.getEstado(),
            "El estado debe ser FINALIZADA tras forzar la finalizacion");
        assertTrue(resultado.getFin().isBefore(LocalDateTime.now().plusSeconds(5)),
            "La fecha de fin debe haberse ajustado al momento actual");
    }

    // NEGATIVO: Pausar votacion ya PAUSADA → debe lanzar excepcion
    @Test
    @DisplayName("No se puede pausar una votacion que ya esta pausada")
    public void ut_noPuedePausarVotacionYaPausada() {
        // 1. DADO
        Long idVotacion = 4L;
        Votacion votacion = new Votacion();
        votacion.setEstado("PAUSADA");

        Mockito.when(votacionRepository.findById(idVotacion))
               .thenReturn(Optional.of(votacion));

        // 2. CUANDO & 3. ENTONCES
        assertThrows(IllegalStateException.class, () ->
            votacionService.pausarVotacion(idVotacion),
            "Debe lanzar excepcion al intentar pausar una votacion ya pausada"
        );
    }

    // NEGATIVO: Finalizar votacion ya FINALIZADA → debe lanzar excepcion
    @Test
    @DisplayName("No se puede finalizar una votacion que ya esta finalizada")
    public void ut_noPuedeFinalizarVotacionYaFinalizada() {
        // 1. DADO
        Long idVotacion = 5L;
        Votacion votacion = new Votacion();
        votacion.setEstado("FINALIZADA");
        votacion.setFin(LocalDateTime.now().minusHours(1));

        Mockito.when(votacionRepository.findById(idVotacion))
               .thenReturn(Optional.of(votacion));

        // 2. CUANDO & 3. ENTONCES
        assertThrows(IllegalStateException.class, () ->
            votacionService.finalizarVotacion(idVotacion),
            "Debe lanzar excepcion al intentar finalizar una votacion ya finalizada"
        );
    }

    // NEGATIVO: Ajustar fecha fin a pasado → debe lanzar excepcion
    @Test
    @DisplayName("No se puede ajustar la fecha de fin a una fecha pasada")
    public void ut_noSePuedeAjustarFechaFinAPasado() {
        // 1. DADO
        Long idVotacion = 6L;
        Votacion votacion = new Votacion();
        votacion.setInicio(LocalDateTime.now().minusHours(2));
        votacion.setFin(LocalDateTime.now().plusHours(1));
        votacion.setEstado(null); // ACTIVA

        Votacion nuevosDatos = new Votacion();
        nuevosDatos.setFin(LocalDateTime.now().minusHours(1)); // Fecha en el pasado

        Mockito.when(votacionRepository.findById(idVotacion))
               .thenReturn(Optional.of(votacion));

        // 2. CUANDO & 3. ENTONCES
        // La validacion de fecha pasada deberia lanzar excepcion
        assertThrows(Exception.class, () ->
            votacionService.editarVotacion(idVotacion, nuevosDatos),
            "Fallo: El sistema permite establecer una fecha de fin en el pasado"
        );
    }
}