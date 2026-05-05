package com.votify.backend.strategies;

import com.votify.backend.models.Votacion;
import com.votify.backend.models.dto.VotoBulkDTO;
import com.votify.backend.models.dto.VotoSimpleDTO;
import org.springframework.stereotype.Component;

@Component
public class ValidacionEstandar implements EstrategiaValidacionVoto {

    @Override
    public void validar(VotoBulkDTO dto, Votacion votacion) {
        for (VotoSimpleDTO v : dto.getVotos()) {
            if (v.getPuntuacion() < 1 || v.getPuntuacion() > 10) {
                throw new RuntimeException("La puntuación debe estar entre 1 y 10");
            }
        }
    }
}
