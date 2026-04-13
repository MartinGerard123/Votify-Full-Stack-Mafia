package com.votify.backend.controllers;

import com.votify.backend.models.Evento;
import com.votify.backend.services.EventoService;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import com.votify.backend.models.ParticipanteResponseDTO;
import com.votify.backend.models.Rol;
import com.votify.backend.models.ParticipanteEvento;

import java.util.List;
import java.util.stream.Collectors;

@CrossOrigin(origins = "*")
@RestController
@RequestMapping("/api/eventos")
public class EventoController {
    
    private final EventoService eventoService;

    public EventoController(EventoService eventoService) {
        this.eventoService = eventoService;
    }

    // OBTENER TODOS LOS EVENTOS (Llega por GET)
    @GetMapping
    public ResponseEntity<List<Evento>> obtenerEventos() {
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

    // ASIGNAR ROL POR EMAIL (Llega por POST)
    @PostMapping("/{idEvento}/participantes")
    public ResponseEntity<?> asignarParticipantePorEmail(@PathVariable Long idEvento, @RequestBody AsignarParticipanteRequest request) {
        try {
            Rol rol = parseRol(request.getRol());
            ParticipanteEvento nuevoParticipante = eventoService.asignarRolParticipante(idEvento, request.getEmail(), rol);
            return ResponseEntity.status(HttpStatus.CREATED).body(nuevoParticipante);
        } catch (IllegalArgumentException e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(e.getMessage());
        } catch(RuntimeException e) {
            String mensaje = e.getMessage();
            if (mensaje != null && mensaje.contains("no existe")) {
                return ResponseEntity.status(HttpStatus.NOT_FOUND).body(mensaje);
            }
            if (mensaje != null && mensaje.toLowerCase().contains("ya está participante")) {
                return ResponseEntity.status(HttpStatus.CONFLICT).body(mensaje);
            }
            return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(mensaje);
        }
    }

    // LISTAR PARTICIPANTES DE UN EVENTO (Llega por GET)
    @GetMapping("/{idEvento}/participantes")
    public ResponseEntity<List<ParticipanteResponseDTO>> obtenerParticipantes(@PathVariable Long idEvento) {
        List<ParticipanteEvento> participantes = eventoService.obtenerParticipantesPorEvento(idEvento);
        List<ParticipanteResponseDTO> response = participantes.stream()
            .map(ParticipanteResponseDTO::fromParticipanteEvento)
            .collect(Collectors.toList());
        return ResponseEntity.ok(response);
    }

    // ACTUALIZAR ROL DE UN PARTICIPANTE (Llega por PUT)
    @PutMapping("/participantes/{idParticipante}")
    public ResponseEntity<ParticipanteEvento> actualizarRol(
            @PathVariable Long idParticipante, 
            @RequestParam Rol nuevoRol) {
        ParticipanteEvento actualizado = eventoService.actualizarRolParticipante(idParticipante, nuevoRol);
        return ResponseEntity.ok(actualizado);
    }

    // ELIMINAR PARTICIPANTE DE UN EVENTO (Llega por DELETE)
    @DeleteMapping("/participantes/{idParticipante}")
    public ResponseEntity<Void> eliminarParticipante(@PathVariable Long idParticipante) {
        eventoService.eliminarParticipante(idParticipante);
        return ResponseEntity.noContent().build();
    }

    // MÉTODO AUXILIAR PARA PARSEAR EL ROL DESDE STRING
    private Rol parseRol(String rolRaw) {
        if (rolRaw == null || rolRaw.isBlank()) {
            throw new IllegalArgumentException("El rol no puede estar vacío");
        }

        return switch (rolRaw.trim().toLowerCase()) {
            case "organizador" -> Rol.ORGANIZADOR;
            case "jurado" -> Rol.JURADO;
            case "participante" -> Rol.PARTICIPANTE;
            case "publico", "público" -> Rol.PUBLICO;
            case "administrador" -> Rol.ADMINISTRADOR;
            default -> throw new IllegalArgumentException("Rol desconocido: " + rolRaw);
        };
    }

    // CLASE INTERNA PARA RECIBIR LA PETICIÓN DE ASIGNAR PARTICIPANTE POR EMAIL
    public static class AsignarParticipanteRequest {
        private String email;
        private String rol;

        public String getEmail() {
            return email;
        }

        public void setEmail(String email) {
            this.email = email;
        }

        public String getRol() {
            return rol;
        }

        public void setRol(String rol) {
            this.rol = rol;
        }
    }
}
