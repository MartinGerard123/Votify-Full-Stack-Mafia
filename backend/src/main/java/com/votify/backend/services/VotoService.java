package com.votify.backend.services;

import com.votify.backend.models.*;
import com.votify.backend.models.dto.RankingDTO;
import com.votify.backend.models.dto.VotoBulkDTO;
import com.votify.backend.models.dto.VotoSimpleDTO;
import com.votify.backend.repositories.*;
import com.votify.backend.factories.VotoFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.util.List;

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
        
        // 1. Validación de rango 1 a 10
        if (puntuacion < 1.0 || puntuacion > 10.0) {
            throw new RuntimeException("Error: La puntuación debe estar entre 1 y 10"); 
        }

        // 2. BUSCAR DATOS
        Votacion votacion = votacionRepository.findById(idVotacion)
            .orElseThrow(() -> new RuntimeException("Error: La votación no existe"));
            
        Usuario usuario = usuarioRepository.findById(idUsuario)
            .orElseThrow(() -> new RuntimeException("Error: El usuario no existe"));

        // NOTA: Aquí tienes un error lógico comparando un Long (getId) con un String ("Participante")
        // Deberías revisar cómo obtienes el rol del usuario según vuestro sistema de roles.

        // 4. REGLA: Un usuario no puede evaluar dos veces el mismo proyecto en la misma votación
        votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(idUsuario, idProyecto, idVotacion)
            .ifPresent(v -> { throw new RuntimeException("Ya has enviado una evaluación para este proyecto"); });

        // 5. GUARDAR EL VOTO 
        // CORRECCIÓN: Pasamos 'puntuacion' en lugar de 'idParticipante' para que coincida con la Factory
        Voto nuevoVoto = votoFactory.fabricarVoto(idUsuario, idVotacion, idProyecto, puntuacion, comentario);
        Voto votoGuardado = votoRepository.save(nuevoVoto);

        // 6. GUARDAR EL DETALLE (Opcional si ya lo guardas en la tabla voto directamente)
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
            // CORRECCIÓN: Nombre del método cambiado de 'crear' a 'fabricarVoto'
            Voto nuevoVoto = votoFactory.fabricarVoto(
                dto.getIdUsuario(), 
                votacion.getId(),
                vDto.getIdProyecto(), 
                vDto.getPuntuacion(), 
                vDto.getComentario()
            );
            Voto votoGuardado = votoRepository.save(nuevoVoto);
            
            // 🔥 GUARDAMOS EL DETALLE PARA QUE EL RANKING LO ENCUENTRE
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

                // Sumamos los puntos que el usuario ya haya gastado en la base de datos para esta votación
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