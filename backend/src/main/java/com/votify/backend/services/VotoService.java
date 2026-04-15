package com.votify.backend.services;

import com.votify.backend.models.*;
import com.votify.backend.models.dto.RankingDTO;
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
    
    // NUEVOS REPOSITORIOS NECESARIOS PARA LA SEGURIDAD
    private final VotacionRepository votacionRepository;
    private final UsuarioRepository usuarioRepository;

    // CONSTRUCTOR ACTUALIZADO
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

        // 2. BUSCAR DATOS PARA VALIDAR ROLES
        Votacion votacion = votacionRepository.findById(idVotacion)
            .orElseThrow(() -> new RuntimeException("Error: La votación no existe"));
            
        Usuario usuario = usuarioRepository.findById(idUsuario)
            .orElseThrow(() -> new RuntimeException("Error: El usuario no existe"));

        // 🔥 3. EL MURO DE SEGURIDAD (Reglas de Negocio)
        Long rolUsuario = usuario.getId(); // Ej: "Participante" o "Jurado"

        if (rolUsuario.equals("Participante") && !votacion.isVotacionPopular()) {
            throw new RuntimeException("Acceso denegado: Esta categoría es exclusiva para el Jurado Experto.");
        }
        
        if (rolUsuario.equals("Jurado") && !votacion.isVotacionExperta()) {
            throw new RuntimeException("Acceso denegado: El Jurado no puede votar en categorías puramente populares.");
        }

        // 4. REGLA: Un usuario no puede evaluar dos veces el mismo proyecto en la misma votación
        votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(idUsuario, idProyecto, idVotacion)
            .ifPresent(v -> { throw new RuntimeException("Ya has enviado una evaluación para este proyecto"); });

        // 5. GUARDAR EL VOTO
        Voto nuevoVoto = votoFactory.fabricarVoto(idUsuario, idVotacion, idProyecto, idParticipante, comentario);
        Voto votoGuardado = votoRepository.save(nuevoVoto);

        // 6. GUARDAR EL DETALLE (Nota numérica)
        DetalleVoto detalle = new DetalleVoto();
        detalle.setIdVoto(votoGuardado.getId());
        detalle.setValorNumerico(puntuacion);
        detalleVotoRepository.save(detalle);

        return votoGuardado;
    }
    
    public List<RankingDTO> obtenerResultadosAnonimos(Long idVotacion) {
        return votoRepository.obtenerRankingSimplificado(idVotacion);
    }
}