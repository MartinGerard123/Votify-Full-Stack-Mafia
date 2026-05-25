package com.votify.backend.controllers;

import com.votify.backend.models.Proyecto;
import com.votify.backend.models.Usuario;
import com.votify.backend.services.ProyectoService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/proyectos")
@CrossOrigin(origins = "*")
public class ProyectoController {

    private final ProyectoService proyectoService;

    public ProyectoController(ProyectoService proyectoService) {
        this.proyectoService = proyectoService;
    }

    // REGISTRAR UN PROYECTO (POST)
    @PostMapping
    public ResponseEntity<Proyecto> crearProyecto(@RequestBody Proyecto proyecto) {
        Proyecto creado = proyectoService.crearProyecto(proyecto);
        return ResponseEntity.ok(creado);
    }

    // AÑADIR PARTICIPANTE A UN PROYECTO (POST)
    @PostMapping("/{id}/participantes")
    public ResponseEntity<Proyecto> anyadirParticipante(
            @PathVariable Long id,
            @RequestBody Map<String, Long> body) {
        Long idUsuario = body.get("idUsuario");
        Proyecto proyecto = proyectoService.anyadirParticipante(id, idUsuario);
        return ResponseEntity.ok(proyecto);
    }

    // OBTENER PARTICIPANTES DE UN PROYECTO (GET)
    @GetMapping("/{id}/participantes")
    public ResponseEntity<List<Usuario>> obtenerParticipantes(@PathVariable Long id) {
        return ResponseEntity.ok(proyectoService.obtenerParticipantes(id));
    }

    // OBTENER TODOS LOS PROYECTOS (GET)
    @GetMapping
    public ResponseEntity<List<Proyecto>> obtenerTodos() {
        return ResponseEntity.ok(proyectoService.obtenerTodos());
    }

    // OBTENER UN PROYECTO POR ID (GET)
    @GetMapping("/{id}")
    public ResponseEntity<Proyecto> obtenerPorId(@PathVariable Long id) {
        return ResponseEntity.ok(proyectoService.obtenerPorId(id));
    }

    // OBTENER PROYECTOS DE UN EVENTO (GET)
    // - ORGANIZADOR / PARTICIPANTE: todos (aprobados + pendientes)
    // - Resto: solo aprobados
    @GetMapping("/evento/{idEvento}")
    public ResponseEntity<List<Proyecto>> obtenerPorEvento(
            @PathVariable Long idEvento,
            @RequestParam(required = false) String rol,
            @RequestParam(required = false) Long idUsuario) {
        List<Proyecto> proyectos;
        if ("ORGANIZADOR".equalsIgnoreCase(rol) || "PARTICIPANTE".equalsIgnoreCase(rol)) {
            proyectos = proyectoService.obtenerPorEvento(idEvento);
        } else {
            proyectos = proyectoService.obtenerAprobadosPorEvento(idEvento);
        }
        return ResponseEntity.ok(proyectos);
    }

    // APROBAR UN PROYECTO (PATCH)
    @PatchMapping("/{id}/aprobar")
    public ResponseEntity<Proyecto> aprobarProyecto(@PathVariable Long id) {
        return ResponseEntity.ok(proyectoService.aprobarProyecto(id));
    }

    // EDITAR UN PROYECTO (PUT)
    @PutMapping("/{id}")
    public ResponseEntity<Proyecto> editarProyecto(@PathVariable Long id, @RequestBody Proyecto proyectoNuevo) {
        Proyecto editado = proyectoService.editarProyecto(id, proyectoNuevo);
        return ResponseEntity.ok(editado);
    }

    // ELIMINAR UN PROYECTO (DELETE)
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> eliminarProyecto(@PathVariable Long id) {
        proyectoService.eliminarProyecto(id);
        return ResponseEntity.noContent().build();
    }

    // OBTENER FEEDBACK DEL PROYECTO (GET)
    @GetMapping("/{id}/feedback")
    public ResponseEntity<List<com.votify.backend.models.dto.ProyectoFeedbackDTO>> obtenerFeedback(
            @PathVariable Long id,
            @RequestParam(required = false) String filtro) {
        return ResponseEntity.ok(proyectoService.obtenerFeedback(id, filtro));
    }
}
