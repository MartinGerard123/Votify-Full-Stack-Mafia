package com.votify.backend.factories;

import com.votify.backend.models.Voto;
import org.springframework.stereotype.Component;
import java.time.LocalDateTime;
import java.util.UUID;

@Component
public class VotoFactory {

    public Voto fabricarVoto(Long idUsuario, Long idVotacion, Long idProyecto, Double puntuacion, String comentario) {
        Voto voto = new Voto();
        
        voto.setIdUsuario(idUsuario);     // Quién vota 
        voto.setIdVotacion(idVotacion);   // A qué sesión pertenece
        voto.setIdProyecto(idProyecto);   // Qué proyecto evalúa
        voto.setPuntuacion(puntuacion);   // Nota asignada 
        voto.setComentario(comentario);   // Justificación del jurado
        
        // Datos automáticos de la fábrica
        voto.setFechaHora(LocalDateTime.now());
        voto.setEsAuditable(true);
        
        // Hash único (UUID) para asegurar que el voto es íntegro y no duplicado
        voto.setHashValidacion(UUID.randomUUID().toString());
        
        return voto;
    }
}