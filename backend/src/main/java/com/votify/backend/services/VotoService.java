package com.votify.backend.services;

import java.util.List;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.votify.backend.factories.VotoFactory;
import com.votify.backend.models.DetalleVoto;
import com.votify.backend.models.DetalleVotoMulticriterio;
import com.votify.backend.models.Proyecto;
import com.votify.backend.models.Usuario;
import com.votify.backend.models.Votacion;
import com.votify.backend.models.Voto;
import com.votify.backend.models.dto.NotaCriterioDTO;
import com.votify.backend.models.dto.RankingDTO;
import com.votify.backend.models.dto.VotoBulkDTO;
import com.votify.backend.models.dto.VotoMulticriterioDTO;
import com.votify.backend.models.dto.VotoMulticriterioRequestDTO;
import com.votify.backend.models.dto.VotoSimpleDTO;
import com.votify.backend.repositories.CriterioRepository;
import com.votify.backend.repositories.DetalleVotoMulticriterioRepository;
import com.votify.backend.repositories.DetalleVotoRepository;
import com.votify.backend.repositories.ProyectoRepository;
import com.votify.backend.repositories.UsuarioRepository;
import com.votify.backend.repositories.VotacionCriterioRepository;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.repositories.VotoCriterioDetalleRepository;
import com.votify.backend.repositories.VotoRepository;

@Service
public class VotoService {

    private final VotoRepository votoRepository;
    private final DetalleVotoRepository detalleVotoRepository;
    private final DetalleVotoMulticriterioRepository detalleVotoMulticriterioRepository;
    private final VotoFactory votoFactory;
    private final VotacionRepository votacionRepository;
    private final UsuarioRepository usuarioRepository;
    private final ProyectoRepository proyectoRepository;
    private final CriterioRepository criterioRepository;
    private final VotacionCriterioRepository votacionCriterioRepository;
    private final VotoCriterioDetalleRepository votoCriterioDetalleRepository;

    public VotoService(VotoRepository votoRepository,
                       DetalleVotoRepository detalleVotoRepository,
                       DetalleVotoMulticriterioRepository detalleVotoMulticriterioRepository,
                       VotoFactory votoFactory,
                       VotacionRepository votacionRepository,
                       UsuarioRepository usuarioRepository,
                       ProyectoRepository proyectoRepository,
                       CriterioRepository criterioRepository,
                       VotacionCriterioRepository votacionCriterioRepository,
                       VotoCriterioDetalleRepository votoCriterioDetalleRepository) {
        this.votoRepository = votoRepository;
        this.detalleVotoRepository = detalleVotoRepository;
        this.detalleVotoMulticriterioRepository = detalleVotoMulticriterioRepository;
        this.votoFactory = votoFactory;
        this.votacionRepository = votacionRepository;
        this.usuarioRepository = usuarioRepository;
        this.proyectoRepository = proyectoRepository;
        this.criterioRepository = criterioRepository;
        this.votacionCriterioRepository = votacionCriterioRepository;
        this.votoCriterioDetalleRepository = votoCriterioDetalleRepository;
    }

    private void validarVotacionActiva(Votacion votacion) {
        String estadoReal = votacion.calcularEstadoReal();
        if ("CERRADA".equals(estadoReal)) {
            throw new RuntimeException("La votación está cerrada");
        }
        if ("PROGRAMADA".equals(estadoReal)) {
            throw new RuntimeException("La votación aún no ha comenzado");
        }
    }

    private void validarAutovoto(Long idUsuario, Long idProyecto, Votacion votacion) {
        if (!votacion.getPermiteAutovoto()) {
            Proyecto proyecto = proyectoRepository.findById(idProyecto)
                .orElseThrow(() -> new RuntimeException("Proyecto no encontrado"));
            boolean esPropietario = proyecto.getParticipantes().stream()
                .anyMatch(p -> p.getId().equals(idUsuario));
            if (esPropietario) {
                throw new RuntimeException("No puedes votar por tu propio proyecto");
            }
        }
    }

    // UT-3: Guardar voto multicriterio con notas por criterio
    @Transactional
    public void guardarVotoMulticriterio(VotoMulticriterioDTO dto) {
        Votacion votacion = votacionRepository.findById(dto.getIdVotacion())
            .orElseThrow(() -> new RuntimeException("Votación no encontrada"));

        validarVotacionActiva(votacion);
        validarAutovoto(dto.getIdUsuario(), dto.getIdProyecto(), votacion);

        if (votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(
                dto.getIdUsuario(), dto.getIdProyecto(), dto.getIdVotacion()).isPresent()) {
            throw new RuntimeException("Ya has evaluado este proyecto en esta votación");
        }

        double puntuacionTotal = dto.getNotas().stream()
            .mapToDouble(n -> n.getNota())
            .average()
            .orElse(0.0);

        Voto voto = votoFactory.fabricarVoto(
            dto.getIdUsuario(), dto.getIdVotacion(),
            dto.getIdProyecto(), puntuacionTotal, dto.getComentario()
        );
        Voto votoGuardado = votoRepository.save(voto);

        for (VotoMulticriterioDTO.NotaCriterioDTO notaDto : dto.getNotas()) {
            DetalleVotoMulticriterio detalle = new DetalleVotoMulticriterio(
                votoGuardado.getId(),
                notaDto.getIdCriterio(),
                notaDto.getNota()
            );
            detalleVotoMulticriterioRepository.save(detalle);
        }
    }

    //  Alias para compatibilidad con VotoController del compañero
    @Transactional
    public void emitirVotoMulticriterio(VotoMulticriterioRequestDTO dto) {
        Votacion votacion = votacionRepository.findById(dto.getIdVotacion())
            .orElseThrow(() -> new RuntimeException("Votación no encontrada"));

        validarVotacionActiva(votacion);
        validarAutovoto(dto.getIdUsuario(), dto.getIdProyecto(), votacion);

        if (votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(
                dto.getIdUsuario(), dto.getIdProyecto(), dto.getIdVotacion()).isPresent()) {
            throw new RuntimeException("Ya has evaluado este proyecto en esta votación");
        }

        double puntuacionTotal = dto.getNotas().stream()
            .mapToDouble(n -> n.getNota())
            .average()
            .orElse(0.0);

        Voto voto = votoFactory.fabricarVoto(
            dto.getIdUsuario(), dto.getIdVotacion(),
            dto.getIdProyecto(), puntuacionTotal, dto.getComentario()
        );
        Voto votoGuardado = votoRepository.save(voto);

        for (NotaCriterioDTO notaDto : dto.getNotas()) {
            DetalleVotoMulticriterio detalle = new DetalleVotoMulticriterio(
                votoGuardado.getId(),
                notaDto.getIdCriterio(),
                notaDto.getNota()
            );
            detalleVotoMulticriterioRepository.save(detalle);
        }
    }

    @Transactional
    public Voto emitirVoto(Long idUsuario, Long idVotacion, Long idProyecto, Long idParticipante, Double puntuacion, String comentario) {
        if (puntuacion < 1.0 || puntuacion > 10.0) {
            throw new RuntimeException("Error: La puntuación debe estar entre 1 y 10");
        }

        Votacion votacion = votacionRepository.findById(idVotacion)
            .orElseThrow(() -> new RuntimeException("Error: La votación no existe"));

        validarVotacionActiva(votacion);
        validarAutovoto(idUsuario, idProyecto, votacion);

        Usuario usuario = usuarioRepository.findById(idUsuario)
            .orElseThrow(() -> new RuntimeException("Error: El usuario no existe"));

        votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(idUsuario, idProyecto, idVotacion)
            .ifPresent(v -> { throw new RuntimeException("Ya has enviado una evaluación para este proyecto"); });

        Voto nuevoVoto = votoFactory.fabricarVoto(idUsuario, idVotacion, idProyecto, puntuacion, comentario);
        Voto votoGuardado = votoRepository.save(nuevoVoto);

        DetalleVoto detalle = new DetalleVoto();
        detalle.setIdVoto(votoGuardado.getId());
        detalle.setValorNumerico(puntuacion);
        detalleVotoRepository.save(detalle);

        return votoGuardado;
    }

    @Transactional
    public void guardarVotosBulk(VotoBulkDTO dto) {
        Votacion votacion = votacionRepository.findById(dto.getIdVotacion())
                .orElseThrow(() -> new RuntimeException("La sesión de votación no existe"));

        for (VotoSimpleDTO vDto : dto.getVotos()) {
            validarAutovoto(dto.getIdUsuario(), vDto.getIdProyecto(), votacion);
        }

        validarReglasDeNegocio(dto, votacion);

        for (VotoSimpleDTO vDto : dto.getVotos()) {
            Voto nuevoVoto = votoFactory.fabricarVoto(
                dto.getIdUsuario(),
                votacion.getId(),
                vDto.getIdProyecto(),
                vDto.getPuntuacion(),
                vDto.getComentario()
            );
            Voto votoGuardado = votoRepository.save(nuevoVoto);

            DetalleVoto detalle = new DetalleVoto();
            detalle.setIdVoto(votoGuardado.getId());
            detalle.setValorNumerico(vDto.getPuntuacion());
            detalleVotoRepository.save(detalle);
        }
    }

    private void validarReglasDeNegocio(VotoBulkDTO dto, Votacion votacion) {
        switch (votacion.getTipoMecanica()) {
            case REPARTO:
                double sumaEnEstaPeticion = dto.getVotos().stream()
                        .mapToDouble(VotoSimpleDTO::getPuntuacion)
                        .sum();

                double puntosYaGastados = votoRepository.sumarPuntosRepartoPorUsuarioYVotacion(dto.getIdUsuario(), votacion.getId());

                if ((sumaEnEstaPeticion + puntosYaGastados) > votacion.getPuntosMaximos()) {
                    throw new RuntimeException("Has superado el límite de puntos. Máximo: "
                        + votacion.getPuntosMaximos() + ", Intentas asignar: " + sumaEnEstaPeticion + " y ya habías gastado: " + puntosYaGastados);
                }
                break;

            case RANKING:
                long puntuacionesDistintas = dto.getVotos().stream()
                        .map(VotoSimpleDTO::getPuntuacion)
                        .distinct()
                        .count();

                if (puntuacionesDistintas != dto.getVotos().size()) {
                    throw new RuntimeException("No puedes asignar la misma posición a dos proyectos.");
                }

                List<Double> permitidos = List.of(10.0, 5.0, 3.0);
                for (VotoSimpleDTO v : dto.getVotos()) {
                    if (!permitidos.contains(v.getPuntuacion())) {
                        throw new RuntimeException("Puntuación no válida para Ranking. Solo se permite 10, 5 o 3.");
                    }
                }
                break;

            default:
                for (VotoSimpleDTO v : dto.getVotos()) {
                    if (v.getPuntuacion() < 1 || v.getPuntuacion() > 10) {
                        throw new RuntimeException("La puntuación debe estar entre 1 y 10");
                    }
                }
                break;
        }
    }

    public List<RankingDTO> obtenerResultadosAnonimos(Long idVotacion) {
        return votoRepository.obtenerRankingSimplificado(idVotacion);
    }
}