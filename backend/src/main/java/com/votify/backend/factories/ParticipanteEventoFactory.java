package com.votify.backend.factories;

import org.springframework.stereotype.Component;

import com.votify.backend.models.Evento;
import com.votify.backend.models.ParticipanteEvento;
import com.votify.backend.models.Rol;
import com.votify.backend.models.Usuario;

@Component
public class ParticipanteEventoFactory {
    
    public ParticipanteEvento fabricarParticipante(Usuario persona, Evento fiesta, Rol tipoRol) {
        ParticipanteEvento nuevaAcreditacion = new ParticipanteEvento();

        nuevaAcreditacion.setUsuario(persona);
        nuevaAcreditacion.setEvento(fiesta);
        nuevaAcreditacion.setRol(tipoRol);

        return nuevaAcreditacion;
    }

}
