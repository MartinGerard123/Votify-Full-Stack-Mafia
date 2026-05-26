package com.votify.backend.observers;

import com.votify.backend.models.Votacion;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

import java.time.LocalDateTime;

@Component
public class LogAuditoriaVotacionObserver implements VotacionObserver {

    private static final Logger log = LoggerFactory.getLogger(LogAuditoriaVotacionObserver.class);

    @Override
    public void onCambioEstado(Votacion votacion, String estadoAnterior, String estadoNuevo) {
        log.info("[VOTACION id={} nombre='{}'] Estado: {} → {} a las {}",
                votacion.getId(),
                votacion.getNombre(),
                estadoAnterior,
                estadoNuevo,
                LocalDateTime.now());
    }
}
