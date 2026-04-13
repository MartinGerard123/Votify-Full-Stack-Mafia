package com.votify.backend.controllers;

import com.votify.backend.models.ParticipanteEvento;
import com.votify.backend.services.ParticipanteEventoService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/participante-evento")
public class ParticipanteEventoController {

    private final ParticipanteEventoService participanteEventoService;

    public ParticipanteEventoController(ParticipanteEventoService participanteEventoService) {
        this.participanteEventoService = participanteEventoService;
    }

    // ASOCIAR USUARIO A EVENTO (POST)
    @PostMapping
    public ResponseEntity<ParticipanteEvento> asociarUsuarioAEvento(@RequestBody Map<String, Object> body) {
        Long idUsuario = Long.valueOf(body.get("idUsuario").toString());
        Long idEvento = Long.valueOf(body.get("idEvento").toString());
        String rol = body.get("rol").toString();
        ParticipanteEvento resultado = participanteEventoService.asociarUsuarioAEvento(idUsuario, idEvento, rol);
        return ResponseEntity.ok(resultado);
    }

    // OBTENER PARTICIPANTES DE UN EVENTO (GET)
    @GetMapping("/evento/{idEvento}")
    public ResponseEntity<List<ParticipanteEvento>> obtenerParticipantes(@PathVariable Long idEvento) {
        return ResponseEntity.ok(participanteEventoService.obtenerParticipantesPorEvento(idEvento));
    }
}