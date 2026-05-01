package com.votify.backend.services;

import com.votify.backend.models.*;
import com.votify.backend.models.dto.NotaCriterioDTO;
import com.votify.backend.models.dto.RankingDTO;
import com.votify.backend.models.dto.VotoBulkDTO;
import com.votify.backend.models.dto.VotoMulticriterioRequestDTO;
import com.votify.backend.models.dto.VotoMulticriterioDTO;
import com.votify.backend.models.dto.VotoSimpleDTO;
import com.votify.backend.repositories.*;
import com.votify.backend.factories.VotoFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Service
public class VotoService {

    private final VotoRepository votoRepository;
    private final DetalleVotoRepository detalleVotoRepository;
    private final DetalleVotoMulticriterioRepository detalleVotoMulticriterioRepository;
    private final VotoFactory votoFactory;
    private final VotacionRepository votacionRepository;
    private final UsuarioRepository usuarioRepository;
    private final CriterioRepository criterioRepository;
    private final VotacionCriterioRepository votacionCriterioRepository;
    private final VotoCriterioDetalleRepository votoCriterioDetalleRepository;

    public VotoService(VotoRepository votoRepository,
                       DetalleVotoRepository detalleVotoRepository,
    public VotoService(VotoRepository votoRepository, 
                       DetalleVotoRepository detalleVotoRepository,
                       DetalleVotoMulticriterioRepository detalleVotoMulticriterioRepository,
                       VotoFactory votoFactory,
                       VotacionRepository votacionRepository,
                       UsuarioRepository usuarioRepository,
                       CriterioRepository criterioRepository,
                       VotacionCriterioRepository votacionCriterioRepository,
                       VotoCriterioDetalleRepository votoCriterioDetalleRepository) {
        this.votoRepository = votoRepository;
        this.detalleVotoRepository = detalleVotoRepository;
        this.detalleVotoMulticriterioRepository = detalleVotoMulticriterioRepository;
        this.votoFactory = votoFactory;
        this.votacionRepository = votacionRepository;
        this.usuarioRepository = usuarioRepository;
        this.criterioRepository = criterioRepository;
        this.votacionCriterioRepository = votacionCriterioRepository;
        this.votoCriterioDetalleRepository = votoCriterioDetalleRepository;
    }

    // UT-3: Guardar voto multicriterio con notas por criterio
    @Transactional
    public void guardarVotoMulticriterio(VotoMulticriterioDTO dto) {
        votacionRepository.findById(dto.getIdVotacion())
            .orElseThrow(() -> new RuntimeException("Votación no encontrada"));

        // Impide doble voto
        if (votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(
                dto.getIdUsuario(), dto.getIdProyecto(), dto.getIdVotacion()).isPresent()) {
            throw new RuntimeException("Ya has evaluado este proyecto en esta votación");
        }

        // Calcular puntuación ponderada para guardar en voto principal
        // Esto permite que el ranking básico también funcione
        double puntuacionTotal = dto.getNotas().stream()
            .mapToDouble(n -> n.getNota())
            .average()
            .orElse(0.0);

        Voto voto = votoFactory.fabricarVoto(
            dto.getIdUsuario(), dto.getIdVotacion(),
            dto.getIdProyecto(), puntuacionTotal, dto.getComentario()
        );
        Voto votoGuardado = votoRepository.save(voto);

        // Guardar el detalle por criterio
        for (VotoMulticriterioDTO.NotaCriterioDTO notaDto : dto.getNotas()) {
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

        // Comprueba que la puntuación esté en el rango permitido
        if (puntuacion < 1.0 || puntuacion > 10.0) {
            throw new RuntimeException("Error: La puntuación debe estar entre 1 y 10");
        }

        // Obtiene los datos de la votación y el usuario
        Votacion votacion = votacionRepository.findById(idVotacion)
            .orElseThrow(() -> new RuntimeException("Error: La votación no existe"));

        Usuario usuario = usuarioRepository.findById(idUsuario)
            .orElseThrow(() -> new RuntimeException("Error: El usuario no existe"));

        // Impide que un usuario vote dos veces el mismo proyecto
        votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(idUsuario, idProyecto, idVotacion)
            .ifPresent(v -> { throw new RuntimeException("Ya has enviado una evaluación para este proyecto"); });

        // Crea y persiste el voto
        Voto nuevoVoto = votoFactory.fabricarVoto(idUsuario, idVotacion, idProyecto, puntuacion, comentario);
        Voto votoGuardado = votoRepository.save(nuevoVoto);

        // Guarda el valor numérico como detalle del voto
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

        validarReglasDeNegocio(dto, votacion);

        for (VotoSimpleDTO vDto : dto.getVotos()) {
            // Genera y guarda cada voto del conjunto
            Voto nuevoVoto = votoFactory.fabricarVoto(
                dto.getIdUsuario(),
                votacion.getId(),
                vDto.getIdProyecto(),
                vDto.getPuntuacion(),
                vDto.getComentario()
            );
            Voto votoGuardado = votoRepository.save(nuevoVoto);

            // Guarda el detalle asociado para el cálculo del ranking
            DetalleVoto detalle = new DetalleVoto();
            detalle.setIdVoto(votoGuardado.getId());
            detalle.setValorNumerico(vDto.getPuntuacion());
            detalleVotoRepository.save(detalle);
        }
    }

    @Transactional
    public void emitirVotoMulticriterio(VotoMulticriterioRequestDTO dto) {
        Votacion votacion = votacionRepository.findById(dto.getIdVotacion())
                .orElseThrow(() -> new RuntimeException("La sesión de votación no existe"));

        if (votacion.getTipoMecanica() != TipoMecanica.MULTICRITERIO) {
            throw new RuntimeException("Esta votación no es de tipo Multicriterio");
        }

        // Impide votar dos veces el mismo proyecto
        votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(
                dto.getIdUsuario(), dto.getIdProyecto(), dto.getIdVotacion())
                .ifPresent(v -> { throw new RuntimeException("Ya has enviado una evaluación para este proyecto"); });

        // Carga los criterios configurados para esta votación
        List<VotacionCriterio> criteriosVotacion = votacionCriterioRepository.findByIdVotacion(dto.getIdVotacion());
        if (criteriosVotacion.isEmpty()) {
            throw new RuntimeException("La votación no tiene criterios configurados");
        }

        // Indexa las notas enviadas por idCriterio para acceso rápido
        Map<Long, Double> notasMap = new HashMap<>();
        for (NotaCriterioDTO n : dto.getNotas()) {
            notasMap.put(n.getIdCriterio(), n.getNota());
        }

        // Valida cada nota y calcula el promedio ponderado: Σ(nota × peso/100)
        double puntuacionPonderada = 0.0;
        for (VotacionCriterio vc : criteriosVotacion) {
            Criterio criterio = criterioRepository.findById(vc.getIdCriterio())
                    .orElseThrow(() -> new RuntimeException("Criterio no encontrado: " + vc.getIdCriterio()));

            Double nota = notasMap.get(vc.getIdCriterio());
            if (nota == null) {
                throw new RuntimeException("Falta la nota para el criterio: " + criterio.getNombre());
            }
            if (nota < criterio.getValorMin() || nota > criterio.getValorMax()) {
                throw new RuntimeException("La nota " + nota + " para '" + criterio.getNombre()
                        + "' debe estar entre " + criterio.getValorMin() + " y " + criterio.getValorMax());
            }

            puntuacionPonderada += nota * (vc.getPeso() / 100.0);
        }

        // Guarda el voto con el promedio ponderado como puntuación final
        Voto nuevoVoto = votoFactory.fabricarVoto(
                dto.getIdUsuario(), dto.getIdVotacion(), dto.getIdProyecto(),
                puntuacionPonderada, dto.getComentario());
        Voto votoGuardado = votoRepository.save(nuevoVoto);

        // Guarda en detalle_voto para que el sistema de ranking existente funcione sin cambios
        DetalleVoto detalle = new DetalleVoto(votoGuardado.getId(), puntuacionPonderada);
        detalleVotoRepository.save(detalle);

        // Guarda el desglose por criterio para auditoría y análisis posterior
        for (NotaCriterioDTO n : dto.getNotas()) {
            VotoCriterioDetalle vcd = new VotoCriterioDetalle(votoGuardado.getId(), n.getIdCriterio(), n.getNota());
            votoCriterioDetalleRepository.save(vcd);
        }
    }

    private void validarReglasDeNegocio(VotoBulkDTO dto, Votacion votacion) {
        switch (votacion.getTipoMecanica()) {
            case REPARTO:
                double sumaEnEstaPeticion = dto.getVotos().stream()
                        .mapToDouble(VotoSimpleDTO::getPuntuacion)
                        .sum();

                // Obtiene los puntos ya consumidos por el usuario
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
