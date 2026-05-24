package com.votify.backend.controllers;

import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.votify.backend.models.Criterio;
import com.votify.backend.models.Votacion;
import com.votify.backend.models.VotacionCriterio;
import com.votify.backend.models.dto.CriterioAsignacionDTO;
import com.votify.backend.models.dto.VotacionCriterioDetalladoDTO;
import com.votify.backend.repositories.CriterioRepository;
import com.votify.backend.repositories.VotacionCriterioRepository;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.repositories.VotoRepository;
import com.votify.backend.services.VotacionCriterioService;
import com.votify.backend.services.VotacionService;

@CrossOrigin(origins = "*")
@RestController
@RequestMapping("/api/votaciones")
public class VotacionController {

    private final VotacionRepository         votacionRepository;
    private final VotacionService            votacionService;
    private final VotacionCriterioService    votacionCriterioService;
    private final VotacionCriterioRepository votacionCriterioRepository;
    private final CriterioRepository         criterioRepository;

    @Autowired
    private VotoRepository votoRepository;

    public VotacionController(VotacionRepository votacionRepository,
                               VotacionService votacionService,
                               VotacionCriterioService votacionCriterioService,
                               VotacionCriterioRepository votacionCriterioRepository,
                               CriterioRepository criterioRepository) {
        this.votacionRepository         = votacionRepository;
        this.votacionService            = votacionService;
        this.votacionCriterioService    = votacionCriterioService;
        this.votacionCriterioRepository = votacionCriterioRepository;
        this.criterioRepository         = criterioRepository;
    }

    // OBTENER LAS VOTACIONES DE UN EVENTO
    @GetMapping("/evento/{idEvento}")
    public ResponseEntity<List<Votacion>> listarPorEvento(@PathVariable Long idEvento) {
        List<Votacion> votaciones = votacionRepository.findByIdEvento(idEvento);
        return ResponseEntity.ok(votaciones);
    }

    // OBTENER LOS PUNTOS GASTADOS POR UN USUARIO EN UNA CATEGORÍA DE REPARTO
    @GetMapping("/{idVotacion}/puntos-gastados/usuario/{idUsuario}")
    public ResponseEntity<Double> obtenerPuntosGastados(@PathVariable Long idVotacion,
                                                         @PathVariable Long idUsuario) {
        Double gastados = votoRepository.sumarPuntosRepartoPorUsuarioYVotacion(idUsuario, idVotacion);
        return ResponseEntity.ok(gastados != null ? gastados : 0.0);
    }

    // CREAR UNA NUEVA VOTACIÓN
    @PostMapping
    public ResponseEntity<?> crearVotacion(@RequestBody Votacion nuevaVotacion) {
        try {
            Votacion guardada = votacionService.crearVotacion(nuevaVotacion);
            return ResponseEntity.ok(guardada);
        } catch (IllegalStateException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }

    // ELIMINAR UNA VOTACIÓN
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> eliminarVotacion(@PathVariable Long id) {
        votacionCriterioRepository.deleteByIdVotacion(id);
        votacionRepository.deleteById(id);
        return ResponseEntity.noContent().build();
    }

    // EDITAR UNA VOTACIÓN
    @PutMapping("/{id}")
    public ResponseEntity<?> editarVotacion(@PathVariable Long id, @RequestBody Votacion votacionNuevosDatos) {
        try {
            Votacion guardada = votacionService.editarVotacion(id, votacionNuevosDatos);
            return ResponseEntity.ok(guardada);
        } catch (IllegalArgumentException e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("error", e.getMessage()));
        } catch (IllegalStateException e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(Map.of("error", e.getMessage()));
        }
    }

    @GetMapping("/{idVotacion}/proyectos-votados/usuario/{idUsuario}")
    public ResponseEntity<List<Long>> obtenerProyectosVotados(
            @PathVariable Long idVotacion, 
            @PathVariable Long idUsuario) {
            
        List<Long> proyectosIds = votacionRepository.obtenerProyectosVotadosPorUsuarioYVotacion(idUsuario, idVotacion);
        return ResponseEntity.ok(proyectosIds);
    }
  
    // OBTENER LAS PUNTUACIONES YA EMITIDAS POR UN USUARIO EN UNA VOTACIÓN
    @GetMapping("/{idVotacion}/puntuaciones-emitidas/usuario/{idUsuario}")
    public ResponseEntity<List<Double>> obtenerPuntuacionesEmitidas(
            @PathVariable Long idVotacion, 
            @PathVariable Long idUsuario) {
        List<Double> puntuaciones = votoRepository.obtenerPuntuacionesEmitidasPorUsuarioYVotacion(idUsuario, idVotacion);
        return ResponseEntity.ok(puntuaciones);
    }

    // OBTENER UNA VOTACIÓN POR ID (necesario para leer permiteAutovoto en el frontend)
    @GetMapping("/{id}")
    public ResponseEntity<?> obtenerPorId(@PathVariable Long id) {
        return votacionRepository.findById(id)
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }

    // CAMBIO MANUAL DE ESTADO POR EL ORGANIZADOR (ABIERTA / CERRADA / PROGRAMADA)
    @PatchMapping("/{id}/estado")
    public ResponseEntity<?> cambiarEstado(@PathVariable Long id, @RequestParam String estado) {
        return votacionRepository.findById(id).map(votacion -> {
            votacion.setEstado(estado);
            votacionRepository.save(votacion);
            return ResponseEntity.ok(votacion);
        }).orElse(ResponseEntity.notFound().build());
    }

    // UT-2: ACTUALIZAR PERMISO DE AUTOVOTO
    @PatchMapping("/{id}/autovoto")
    public ResponseEntity<?> actualizarAutovoto(@PathVariable Long id,
                                                 @RequestParam boolean permite) {
        return votacionRepository.findById(id).map(votacion -> {
            votacion.setPermiteAutovoto(permite);
            votacionRepository.save(votacion);
            return ResponseEntity.ok(votacion);
        }).orElse(ResponseEntity.notFound().build());
    }

    // ACTUALIZAR ANONIMATO
    @PatchMapping("/{id}/anonima")
    public ResponseEntity<?> actualizarAnonima(@PathVariable Long id,
                                                @RequestParam boolean valor) {
        return votacionRepository.findById(id).map(votacion -> {
            votacion.setEsAnonima(valor);
            votacionRepository.save(votacion);
            return ResponseEntity.ok(votacion);
        }).orElse(ResponseEntity.notFound().build());
    }

    // ACTUALIZAR COMENTARIOS OBLIGATORIOS
    @PatchMapping("/{id}/comentarios-obligatorios")
    public ResponseEntity<?> actualizarComentariosObligatorios(@PathVariable Long id,
                                                                @RequestParam boolean valor) {
        return votacionRepository.findById(id).map(votacion -> {
            votacion.setComentariosObligatorios(valor);
            votacionRepository.save(votacion);
            return ResponseEntity.ok(votacion);
        }).orElse(ResponseEntity.notFound().build());
    }

    // UT-3: OBTENER CRITERIOS DETALLADOS DE UNA VOTACIÓN MULTICRITERIO
    @GetMapping("/{id}/criterios")
    public ResponseEntity<List<VotacionCriterioDetalladoDTO>> obtenerCriterios(@PathVariable Long id) {
        List<VotacionCriterio> lista = votacionCriterioRepository.findByIdVotacion(id);
        List<VotacionCriterioDetalladoDTO> resultado = lista.stream().map(vc -> {
            Criterio criterio = criterioRepository.findById(vc.getIdCriterio())
                    .orElseThrow(() -> new RuntimeException("Criterio no encontrado: " + vc.getIdCriterio()));
            return new VotacionCriterioDetalladoDTO(
                    vc.getId(), vc.getIdCriterio(),
                    criterio.getNombre(), criterio.getValorMin(), criterio.getValorMax(),
                    vc.getPeso()
            );
        }).collect(Collectors.toList());
        return ResponseEntity.ok(resultado);
    }

    // UT-3: ASIGNAR O REEMPLAZAR CRITERIOS DE UNA VOTACIÓN MULTICRITERIO
    @PostMapping("/{id}/criterios")
    public ResponseEntity<?> asignarCriterios(@PathVariable Long id,
                                               @RequestBody List<CriterioAsignacionDTO> criterios) {
        try {
            votacionCriterioRepository.deleteByIdVotacion(id);

            for (CriterioAsignacionDTO dto : criterios) {
                Long idCriterio = dto.getIdCriterio();

                if (idCriterio == null) {
                    Criterio nuevo = new Criterio();
                    nuevo.setNombre(dto.getNombre());
                    nuevo.setValorMin(dto.getValorMin() != null ? dto.getValorMin() : 0.0);
                    nuevo.setValorMax(dto.getValorMax() != null ? dto.getValorMax() : 10.0);
                    nuevo.setEsPredefinido(false);
                    nuevo = criterioRepository.save(nuevo);
                    idCriterio = nuevo.getId();
                }

                VotacionCriterio vc = new VotacionCriterio(id, idCriterio, dto.getPeso());
                votacionCriterioRepository.save(vc);
            }

            return ResponseEntity.ok(Map.of("message", "Criterios asignados correctamente"));
        } catch (Exception e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }

    // PAUSAR VOTACIÓN
    @PatchMapping("/{id}/pausar")
    public ResponseEntity<?> pausarVotacion(@PathVariable Long id) {
        try {
            Votacion guardada = votacionService.pausarVotacion(id);
            return ResponseEntity.ok(guardada);
        } catch (IllegalArgumentException e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("error", e.getMessage()));
        } catch (IllegalStateException e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(Map.of("error", e.getMessage()));
        }
    }

    // REANUDAR VOTACIÓN
    @PatchMapping("/{id}/reanudar")
    public ResponseEntity<?> reanudarVotacion(@PathVariable Long id) {
        try {
            Votacion guardada = votacionService.reanudarVotacion(id);
            return ResponseEntity.ok(guardada);
        } catch (IllegalArgumentException e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("error", e.getMessage()));
        } catch (IllegalStateException e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(Map.of("error", e.getMessage()));
        }
    }

    // FINALIZAR VOTACIÓN
    @PatchMapping("/{id}/finalizar")
    public ResponseEntity<?> finalizarVotacion(@PathVariable Long id) {
        try {
            Votacion guardada = votacionService.finalizarVotacion(id);
            return ResponseEntity.ok(guardada);
        } catch (IllegalArgumentException e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("error", e.getMessage()));
        } catch (IllegalStateException e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(Map.of("error", e.getMessage()));
        }
    }
}