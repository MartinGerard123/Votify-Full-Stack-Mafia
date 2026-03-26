package com.votify.backend.factories;

import com.votify.backend.models.Evento;
import org.springframework.stereotype.Component;

@Component
public class EventoFactory {

    public Evento fabricarEventoNuevo(Evento datosCrudos) {
        Evento eventoNuevo = new Evento();
        
        eventoNuevo.setNombre(datosCrudos.getNombre());
        eventoNuevo.setDescripcion(datosCrudos.getDescripcion());
        eventoNuevo.setReglasVotacion(datosCrudos.getReglasVotacion());
        
        eventoNuevo.setEstado("CREADO"); 
        
        return eventoNuevo;
    }
}