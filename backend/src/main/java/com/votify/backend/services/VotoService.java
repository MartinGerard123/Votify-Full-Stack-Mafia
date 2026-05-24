package com.votify.backend.services;

import java.util.EnumMap;
import java.util.List;
import java.util.Map;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.votify.backend.factories.VotoFactory;
import com.votify.backend.models.DetalleVoto;
import com.votify.backend.models.Proyecto;
import com.votify.backend.models.TipoMecanica;
import com.votify.backend.models.Usuario;
import com.votify.backend.models.Votacion;
import com.votify.backend.models.Voto;
import com.votify.backend.models.dto.NotaCriterioDTO;
import com.votify.backend.models.dto.RankingDTO;
import com.votify.backend.models.dto.VotoBulkDTO;
import com.votify.backend.models.dto.VotoMulticriterioRequestDTO;
import com.votify.backend.repositories.CriterioRepository;
import com.votify.backend.repositories.DetalleVotoMulticriterioRepository;
import com.votify.backend.repositories.DetalleVotoRepository;
import com.votify.backend.repositories.ProyectoRepository;
import com.votify.backend.repositories.UsuarioRepository;
import com.votify.backend.repositories.VotacionCriterioRepository;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.repositories.VotoCriterioDetalleRepository;
import com.votify.backend.repositories.VotoRepository;
import com.votify.backend.strategies.EstrategiaValidacionVoto;
import com.votify.backend.strategies.ValidacionEstandar;
import com.votify.backend.strategies.ValidacionMulticriterio;
import com.votify.backend.strategies.ValidacionReparto;
import com.votify.backend.strategies.ValidacionRanking;
import com.votify.backend.template.ProcesadorDesdeVotoMulticriterioRequestDTO;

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

    // Strategy Pattern: mapa de estrategias de validación por tipo de mecánica
    private final Map<TipoMecanica, EstrategiaValidacionVoto> estrategiasValidacion;

    public VotoService(VotoRepository votoRepository,
                       DetalleVotoRepository detalleVotoRepository,
                       DetalleVotoMulticriterioRepository detalleVotoMulticriterioRepository,
                       VotoFactory votoFactory,
                       VotacionRepository votacionRepository,
                       UsuarioRepository usuarioRepository,
                       ProyectoRepository proyectoRepository,
                       CriterioRepository criterioRepository,
                       VotacionCriterioRepository votacionCriterioRepository,
                       ValidacionEstandar validacionEstandar,
                       ValidacionReparto validacionReparto,
                       ValidacionRanking validacionRanking,
                       ValidacionMulticriterio validacionMulticriterio) {
        this.votoRepository = votoRepository;
        this.detalleVotoRepository = detalleVotoRepository;
        this.detalleVotoMulticriterioRepository = detalleVotoMulticriterioRepository;
        this.votoFactory = votoFactory;
        this.votacionRepository = votacionRepository;
        this.usuarioRepository = usuarioRepository;
        this.proyectoRepository = proyectoRepository;
        this.criterioRepository = criterioRepository;
        this.votacionCriterioRepository = votacionCriterioRepository;

        this.estrategiasValidacion = new EnumMap<>(TipoMecanica.class);
        this.estrategiasValidacion.put(TipoMecanica.ESTANDAR,      validacionEstandar);
        this.estrategiasValidacion.put(TipoMecanica.REPARTO,        validacionReparto);
        this.estrategiasValidacion.put(TipoMecanica.RANKING,        validacionRanking);
        this.estrategiasValidacion.put(TipoMecanica.MULTICRITERIO,  validacionMulticriterio);
    }

    private void validarVotacionActiva(Votacion votacion) {
        String estadoReal = votacion.calcularEstadoReal();
        if ("CERRADA".equals(estadoReal) || "FINALIZADA".equals(estadoReal)) {
            throw new RuntimeException("La votación está cerrada");
        }
        if ("PAUSADA".equals(estadoReal)) {
            throw new RuntimeException("La votación está congelada/pausada");
        }
        if ("PROGRAMADA".equals(estadoReal) || "CREADA".equals(estadoReal)) {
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

    // Template Method Pattern: delega el procesamiento al procesador concreto según el DTO
    @Transactional
    public void emitirVotoMulticriterio(VotoMulticriterioRequestDTO dto) {
        new ProcesadorDesdeVotoMulticriterioRequestDTO(
            dto, votoRepository, detalleVotoMulticriterioRepository,
            votoFactory, votacionRepository, proyectoRepository
        ).procesar();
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

        // AÑADIMOS VALIDACIÓN DE SEGURIDAD PARA MECÁNICA RANKING
        if (votacion.getTipoMecanica() == TipoMecanica.RANKING) {
            List<Double> permitidos = List.of(10.0, 5.0, 3.0);
            if (!permitidos.contains(puntuacion)) {
                throw new RuntimeException("Puntuación no válida para Ranking. Solo se permite 10, 5 o 3.");
            }
            List<Double> usadas = votoRepository.obtenerPuntuacionesEmitidasPorUsuarioYVotacion(idUsuario, idVotacion);
            if (usadas.contains(puntuacion)) {
                throw new RuntimeException("Ya has asignado esta posición a otro proyecto en esta categoría.");
            }
        }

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

        validarVotacionActiva(votacion);

        for (var vDto : dto.getVotos()) {
            validarAutovoto(dto.getIdUsuario(), vDto.getIdProyecto(), votacion);
        }

        // Strategy Pattern: selecciona la estrategia según el tipo de mecánica
        EstrategiaValidacionVoto estrategia = estrategiasValidacion
                .getOrDefault(votacion.getTipoMecanica(), estrategiasValidacion.get(TipoMecanica.ESTANDAR));
        estrategia.validar(dto, votacion);

        for (var vDto : dto.getVotos()) {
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

    public List<RankingDTO> obtenerResultadosAnonimos(Long idVotacion) {
        return votoRepository.obtenerRankingSimplificado(idVotacion);
    }
}
