package com.votify.backend.controllers;

import com.votify.backend.models.Evento;
import com.votify.backend.services.EventoService;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import com.votify.backend.models.Rol;
import com.votify.backend.models.ParticipanteEvento;

import java.util.List;

@CrossOrigin(origins = "*") // 🔥 Súper importante para que Flutter Web funcione
@RestController
@RequestMapping("/api/eventos")
public class EventoController {
    
    private final EventoService eventoService;

    public EventoController(EventoService eventoService) {
        this.eventoService = eventoService;
    }

    // 🔥 EL MÉTODO PERDIDO: OBTENER TODOS LOS EVENTOS (Llega por GET)
    @GetMapping
    public ResponseEntity<List<Evento>> obtenerEventos() {
        // Asumo que tu servicio tiene un método llamado listarEventos, obtenerTodos, o findAll. 
        // Cámbialo si se llama diferente en tu EventoService.
        List<Evento> lista = eventoService.obtenerTodosLosEventos(); 
        return ResponseEntity.ok(lista);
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

    // Reemplaza tu método editarEvento en EventoController.java por este:
       @PutMapping("/{id}")
        public ResponseEntity<?> editarEvento(@PathVariable Long id, @RequestBody Evento eventoNuevosDatos) {
             try {
                  Evento eventoEditado = eventoService.editarEvento(id, eventoNuevosDatos);
                  return ResponseEntity.ok(eventoEditado);
             } catch (RuntimeException e) {
        // Si el servicio lanza el error, devolvemos un 400
        return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(e.getMessage());
    }
}

    // ASIGNAR ROL (Llega por POST)
    @PostMapping("/{idEvento}/asignar-rol")
    public ResponseEntity<?> asignarRol(@PathVariable Long idEvento, @RequestParam Long idUsuario, @RequestParam Rol rol) {
        try {
            ParticipanteEvento nuevoParticipante = eventoService.asignarRolParticipante(idEvento, idUsuario, rol);
            return ResponseEntity.status(HttpStatus.CREATED).body(nuevoParticipante);
        } catch(RuntimeException e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(e.getMessage());
        }
    }
}