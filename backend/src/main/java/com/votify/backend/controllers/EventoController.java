package com.votify.backend.controllers;

import com.votify.backend.models.Evento;
import com.votify.backend.services.EventoService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/eventos")
public class EventoController {
    
    private final EventoService eventoService;

    public EventoController(EventoService eventoService) {
        this.eventoService = eventoService;
    }

    // CREAR UN EVENTO (Llega por POST)
    @PostMapping
    public ResponseEntity<Evento> crearEvento(@RequestBody Evento eventoCrudo) {
        Evento eventoCreado = eventoService.crearEvento(eventoCrudo);
        return ResponseEntity.ok(eventoCreado);
    }

    // ELIMINAR/CANCELAR UN EVENTO (Llega por DELETE)
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> eliminarEvento(@PathVariable Long id) {
        eventoService.eliminarOCancelarEvento(id);
        return ResponseEntity.noContent().build();
    }

    // EDITAR UN EVENTO (Llega por PUT)
    @DeleteMapping("/{id}")
    public ResponseEntity<Evento> editarEvento(@PathVariable Long id, @RequestBody Evento eventoNuevosDatos) {
        Evento eventoEditado = eventoService.editarEvento(id, eventoNuevosDatos);
        return ResponseEntity.ok(eventoEditado);
    }

}
