package com.votify.backend.strategies;

import com.votify.backend.models.Votacion;
import com.votify.backend.models.dto.VotoBulkDTO;
import com.votify.backend.models.dto.VotoSimpleDTO;
import com.votify.backend.repositories.VotoRepository;
import org.springframework.stereotype.Component;

import java.util.List;

@Component
public class ValidacionRanking implements EstrategiaValidacionVoto {

    private final VotoRepository votoRepository;

    public ValidacionRanking(VotoRepository votoRepository) {
        this.votoRepository = votoRepository;
    }

    @Override
    public void validar(VotoBulkDTO dto, Votacion votacion) {
        long puntuacionesDistintas = dto.getVotos().stream()
                .map(VotoSimpleDTO::getPuntuacion)
                .distinct()
                .count();

        if (puntuacionesDistintas != dto.getVotos().size()) {
            throw new RuntimeException("No puedes asignar la misma posición a dos proyectos.");
        }

        List<Double> usadas = votoRepository.obtenerPuntuacionesEmitidasPorUsuarioYVotacion(dto.getIdUsuario(), votacion.getId());
        List<Double> permitidos = List.of(10.0, 5.0, 3.0);
        
        for (VotoSimpleDTO v : dto.getVotos()) {
            if (!permitidos.contains(v.getPuntuacion())) {
                throw new RuntimeException("Puntuación no válida para Ranking. Solo se permite 10, 5 o 3.");
            }
            if (usadas.contains(v.getPuntuacion())) {
                throw new RuntimeException("Ya has asignado esta posición a otro proyecto en esta categoría.");
            }
        }
    }
}
