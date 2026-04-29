package com.votify.backend.services;

import com.votify.backend.models.Premio;
import com.votify.backend.repositories.PremioRepository;
import com.votify.backend.repositories.VotacionRepository;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class PremioService {

    private final PremioRepository   premioRepository;
    private final VotacionRepository votacionRepository;

    public PremioService(PremioRepository premioRepository,
                          VotacionRepository votacionRepository) {
        this.premioRepository   = premioRepository;
        this.votacionRepository = votacionRepository;
    }

    // OBTENER PREMIOS DE UNA VOTACIÓN
    public List<Premio> obtenerPorVotacion(Long idVotacion) {
        return premioRepository.findByIdVotacionOrderByOrdenAsc(idVotacion);
    }

    // CREAR PREMIO PARA UNA VOTACIÓN
    public Premio crearPremio(Premio premio) {
        if (premio.getNombre() == null || premio.getNombre().isBlank()) {
            throw new IllegalArgumentException("El nombre del premio no puede estar vacío");
        }
        if (premio.getOrden() == null || premio.getOrden() < 1) {
            throw new IllegalArgumentException("El orden debe ser un número positivo");
        }
        if (!votacionRepository.existsById(premio.getIdVotacion())) {
            throw new RuntimeException("Votación no encontrada con id: " + premio.getIdVotacion());
        }
        return premioRepository.save(premio);
    }

    // ELIMINAR PREMIO
    public void eliminarPremio(Long id) {
        if (!premioRepository.existsById(id)) {
            throw new RuntimeException("Premio no encontrado con id: " + id);
        }
        premioRepository.deleteById(id);
    }
}