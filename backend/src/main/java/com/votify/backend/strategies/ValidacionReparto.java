package com.votify.backend.strategies;

import com.votify.backend.models.Votacion;
import com.votify.backend.models.dto.VotoBulkDTO;
import com.votify.backend.repositories.VotoRepository;
import org.springframework.stereotype.Component;

@Component
public class ValidacionReparto implements EstrategiaValidacionVoto {

    private final VotoRepository votoRepository;

    public ValidacionReparto(VotoRepository votoRepository) {
        this.votoRepository = votoRepository;
    }

    @Override
    public void validar(VotoBulkDTO dto, Votacion votacion) {
        double sumaEnEstaPeticion = dto.getVotos().stream()
                .mapToDouble(v -> v.getPuntuacion())
                .sum();

        double puntosYaGastados = votoRepository
                .sumarPuntosRepartoPorUsuarioYVotacion(dto.getIdUsuario(), votacion.getId());

        if ((sumaEnEstaPeticion + puntosYaGastados) > votacion.getPuntosMaximos()) {
            throw new RuntimeException("Has superado el límite de puntos. Máximo: "
                + votacion.getPuntosMaximos()
                + ", Intentas asignar: " + sumaEnEstaPeticion
                + " y ya habías gastado: " + puntosYaGastados);
        }
    }
}
