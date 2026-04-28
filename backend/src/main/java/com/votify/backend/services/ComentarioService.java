package com.votify.backend.services;

import com.votify.backend.models.dto.ComentarioDTO;
import com.votify.backend.repositories.VotoRepository;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.List;

@Service
public class ComentarioService {

    private final VotoRepository votoRepository;

    public ComentarioService(VotoRepository votoRepository) {
        this.votoRepository = votoRepository;
    }

    public List<ComentarioDTO> obtenerComentariosPorProyecto(Long idProyecto) {

        List<Object[]> votos = votoRepository.findComentariosByIdProyecto(idProyecto);

        List<ComentarioDTO> resultado = new ArrayList<>();

        for (Object[] fila : votos) {
            String categoria = (String) fila[0];
            String comentario = (String) fila[1];

            if (comentario == null || comentario.isBlank()) continue;

            resultado.add(new ComentarioDTO(categoria, comentario));
        }

        return resultado;
    }

}
