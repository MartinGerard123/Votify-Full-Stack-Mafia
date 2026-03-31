package com.votify.backend.services;

import com.votify.backend.models.dto.ComentarioDTO;
import com.votify.backend.repositories.VotoRepository;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Service
public class ComentarioService {

    private final VotoRepository votoRepository;

    public ComentarioService(VotoRepository votoRepository) {
        this.votoRepository = votoRepository;
    }

    // OBTENER COMENTARIOS DE UN PROYECTO (con anonimato del jurado)
    public List<ComentarioDTO> obtenerComentariosPorProyecto(Long idProyecto) {

        // Obtenemos los votos que tienen comentario para ese proyecto
        List<Object[]> votos = votoRepository.findComentariosByIdProyecto(idProyecto);

        List<ComentarioDTO> resultado = new ArrayList<>();

        // Mapa para asignar alias anónimos: jurado_id → "Evaluador 1", "Evaluador 2"...
        Map<Long, String> aliasMap = new HashMap<>();
        int[] contador = {1};

        for (Object[] fila : votos) {
            Long idUsuario = ((Number) fila[0]).longValue();
            String comentario = (String) fila[1];

            // Si el comentario está vacío lo ignoramos
            if (comentario == null || comentario.isBlank()) continue;

            // Asignamos alias anónimo si no tiene uno todavía
            aliasMap.putIfAbsent(idUsuario, "Evaluador " + contador[0]++);
            String alias = aliasMap.get(idUsuario);

            resultado.add(new ComentarioDTO(alias, comentario));
        }

        return resultado;
    }

}