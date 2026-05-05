package com.votify.backend.strategies;

import com.votify.backend.models.Votacion;
import com.votify.backend.models.dto.VotoBulkDTO;
import com.votify.backend.models.dto.VotoSimpleDTO;
import org.springframework.stereotype.Component;

import java.util.List;

@Component
public class ValidacionRanking implements EstrategiaValidacionVoto {

    @Override
    public void validar(VotoBulkDTO dto, Votacion votacion) {
        long puntuacionesDistintas = dto.getVotos().stream()
                .map(VotoSimpleDTO::getPuntuacion)
                .distinct()
                .count();

        if (puntuacionesDistintas != dto.getVotos().size()) {
            throw new RuntimeException("No puedes asignar la misma posición a dos proyectos.");
        }

        List<Double> permitidos = List.of(10.0, 5.0, 3.0);
        for (VotoSimpleDTO v : dto.getVotos()) {
            if (!permitidos.contains(v.getPuntuacion())) {
                throw new RuntimeException("Puntuación no válida para Ranking. Solo se permite 10, 5 o 3.");
            }
        }
    }
}
