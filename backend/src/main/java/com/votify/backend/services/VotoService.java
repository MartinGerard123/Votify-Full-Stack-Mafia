package com.votify.backend.services;

import java.util.List;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.votify.backend.factories.VotoFactory;
import com.votify.backend.models.DetalleVoto;
import com.votify.backend.models.Usuario;
import com.votify.backend.models.Votacion;
import com.votify.backend.models.Voto;
import com.votify.backend.models.dto.RankingDTO;
import com.votify.backend.models.dto.VotoBulkDTO;
import com.votify.backend.models.dto.VotoSimpleDTO;
import com.votify.backend.repositories.DetalleVotoRepository;
import com.votify.backend.repositories.UsuarioRepository;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.repositories.VotoRepository;

@Service
public class VotoService {

    private final VotoRepository votoRepository;
    private final DetalleVotoRepository detalleVotoRepository;
    private final VotoFactory votoFactory;
    private final VotacionRepository votacionRepository;
    private final UsuarioRepository usuarioRepository;

    public VotoService(VotoRepository votoRepository, 
                       DetalleVotoRepository detalleVotoRepository, 
                       VotoFactory votoFactory,
                       VotacionRepository votacionRepository,
                       UsuarioRepository usuarioRepository) {
        this.votoRepository = votoRepository;
        this.detalleVotoRepository = detalleVotoRepository;
        this.votoFactory = votoFactory;
        this.votacionRepository = votacionRepository;
        this.usuarioRepository = usuarioRepository;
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