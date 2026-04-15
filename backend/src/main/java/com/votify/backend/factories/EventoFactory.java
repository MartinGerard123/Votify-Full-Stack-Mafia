package com.votify.backend.factories;

import org.springframework.stereotype.Component;

import com.votify.backend.models.Evento;

@Component
public class EventoFactory {

    public Evento fabricarEventoNuevo(Evento datosCrudos) {
        Evento eventoNuevo = new Evento();
        
        eventoNuevo.setNombre(datosCrudos.getNombre());
        eventoNuevo.setDescripcion(datosCrudos.getDescripcion());
        
        eventoNuevo.setEstado("CREADO"); 
        
        return eventoNuevo;
    }
}