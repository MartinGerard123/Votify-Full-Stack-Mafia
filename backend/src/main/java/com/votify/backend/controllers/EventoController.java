package com.votify.backend.controllers;

import com.votify.backend.models.Evento;
import com.votify.backend.services.EventoService;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import com.votify.backend.models.dto.ParticipanteResponseDTO;
import com.votify.backend.models.Rol;
import com.votify.backend.models.ParticipanteEvento;
import com.votify.backend.models.dto.EventoDTO;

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
    // Añadimos @RequestParam para recibir opcionalmente la ID de quien hace la petición
    public ResponseEntity<List<EventoDTO>> obtenerEventos(@RequestParam(required = false) Long idUsuario) {
        System.out.println("-> Solicitud GET /eventos recibida. Param idUsuario = " + idUsuario);
        List<EventoDTO> lista = eventoService.obtenerTodosLosEventosConRol(idUsuario); 
        return ResponseEntity.ok(lista);
    }

    // CREAR UN EVENTO (Llega por POST)
    @PostMapping
    // Añadimos el idUsuario como parámetro para saber quién lo está creando
    public ResponseEntity<Evento> crearEvento(@RequestParam(required = false) Long idUsuario, @RequestBody Evento eventoCrudo) {
        System.out.println("-> Solicitud POST /eventos (CREAR) recibida. Param idUsuario = " + idUsuario);
        Evento eventoCreado = eventoService.crearEvento(eventoCrudo, idUsuario);
        return ResponseEntity.ok(eventoCreado);
    }

    // ELIMINAR/CANCELAR UN EVENTO (Llega por DELETE)
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> eliminarEvento(@PathVariable Long id) {
        eventoService.eliminarOCancelarEvento(id);
        return ResponseEntity.noContent().build();
    }

    @PutMapping("/{id}")
    public ResponseEntity<?> editarEvento(@PathVariable Long id, @RequestBody Evento eventoNuevosDatos) {
        try {
            Evento eventoEditado = eventoService.editarEvento(id, eventoNuevosDatos);
            return ResponseEntity.ok(eventoEditado);
        } catch (RuntimeException e) {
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

    // UNIRSE A UN EVENTO COMO PÚBLICO (Llega por POST)
    @PostMapping("/{idEvento}/unirse")
    public ResponseEntity<?> unirseComoPublico(@PathVariable Long idEvento, @RequestParam Long idUsuario) {
        try {
            ParticipanteEvento nuevoParticipante = eventoService.asignarRolParticipante(idEvento, idUsuario, Rol.PUBLICO);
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
