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

    public VotoService(VotoRepository votoRepository, DetalleVotoRepository detalleVotoRepository, VotoFactory votoFactory) {
        this.votoRepository = votoRepository;
        this.detalleVotoRepository = detalleVotoRepository;
        this.votoFactory = votoFactory;
    }

    // Registra la evaluación de un jurado.
    @Transactional
    public Voto emitirVoto(Long idUsuario, Long idVotacion, Long idProyecto, Long idParticipante, Double puntuacion, String comentario) {
        
        // 🔥 AÑADE ESTO: Validación de rango 1 a 10
        if (puntuacion < 1.0 || puntuacion > 10.0) {
            throw new RuntimeException("Error: La puntuación debe estar entre 1 y 10"); }

        // REGLA DE NEGOCIO: Un jurado no puede evaluar dos veces el mismo proyecto
        votoRepository.findByIdUsuarioAndIdProyectoAndIdVotacion(idUsuario, idProyecto, idVotacion)
            .ifPresent(v -> { throw new RuntimeException("Ya has enviado una evaluación para este proyecto"); });

        // LA FÁBRICA: Creamos el objeto Voto
        Voto nuevoVoto = votoFactory.fabricarVoto(idUsuario, idVotacion, idProyecto, idParticipante, comentario);
        Voto votoGuardado = votoRepository.save(nuevoVoto);

        // GUARDAR EL DETALLE: Aquí registramos la nota numérica (1-10)
        DetalleVoto detalle = new DetalleVoto();
        detalle.setIdVoto(votoGuardado.getId());
        detalle.setValorNumerico(puntuacion);
        detalleVotoRepository.save(detalle);

        return votoGuardado;
    }
    
    // Obtiene los resultados sin revelar la identidad de los votantes
    public List<RankingDTO> obtenerResultadosAnonimos(Long idVotacion) {
        return votoRepository.obtenerRankingSimplificado(idVotacion);
    }
}