package com.votify.backend.observers;

import com.votify.backend.models.Proyecto;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

import java.time.LocalDateTime;

@Component
public class LogAuditoriaProyectoObserver implements ProyectoObserver {

    private static final Logger log = LoggerFactory.getLogger(LogAuditoriaProyectoObserver.class);

    @Override
    public void onProyectoAprobado(Proyecto proyecto) {
        log.info("[PROYECTO id={} titulo='{}'] Aprobado a las {}",
                proyecto.getId(),
                proyecto.getTitulo(),
                LocalDateTime.now());
    }
}
