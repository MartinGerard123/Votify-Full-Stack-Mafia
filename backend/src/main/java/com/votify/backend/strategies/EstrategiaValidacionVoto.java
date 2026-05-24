package com.votify.backend.strategies;

import com.votify.backend.models.Votacion;
import com.votify.backend.models.dto.VotoBulkDTO;

public interface EstrategiaValidacionVoto {
    void validar(VotoBulkDTO dto, Votacion votacion);
}
