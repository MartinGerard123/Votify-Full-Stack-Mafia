package com.votify.backend.strategies;

import com.votify.backend.models.Votacion;
import com.votify.backend.models.dto.VotoBulkDTO;
import org.springframework.stereotype.Component;

@Component
public class ValidacionMulticriterio implements EstrategiaValidacionVoto {

    @Override
    public void validar(VotoBulkDTO dto, Votacion votacion) {
        throw new RuntimeException(
            "Las votaciones multicriterio no usan el endpoint /bulk. " +
            "Usa POST /api/votos/multicriterio con las notas por criterio."
        );
    }
}
