package com.votify.backend.factories;

import com.votify.backend.models.Voto;
import org.springframework.stereotype.Component;
import java.time.LocalDateTime;
import java.util.UUID;

@Component
public class VotoFactory {

    public Voto fabricarVoto(Long idUsuario, Long idVotacion, Long idProyecto, Long idParticipante, String comentario) {
        Voto voto = new Voto();
        
        // Datos que vienen de la interfaz o el contexto
        voto.setIdUsuario(idUsuario);     // Auditoría interna
        voto.setIdVotacion(idVotacion);   // Sesión de votación
        voto.setIdProyecto(idProyecto);   // Proyecto evaluado
        voto.setIdParticipante(idParticipante);
        voto.setComentario(comentario);   // Texto del jurado
        
        // Datos automáticos de la fábrica
        voto.setFechaHora(LocalDateTime.now());
        voto.setEsAuditable(true);
        
        // Hash único (UUID) para asegurar que el voto es íntegro
        voto.setHashValidacion(UUID.randomUUID().toString());
        
        return voto;
    }
}
