package com.votify.backend.services;

import com.votify.backend.models.VotacionCriterio;
import com.votify.backend.models.dto.AsignarCriterioDTO;
import com.votify.backend.repositories.VotacionCriterioRepository;
import com.votify.backend.repositories.VotacionRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class VotacionCriterioService {

    private final VotacionCriterioRepository criterioRepo;
    private final VotacionRepository votacionRepo;

    public VotacionCriterioService(VotacionCriterioRepository criterioRepo,
                                    VotacionRepository votacionRepo) {
        this.criterioRepo = criterioRepo;
        this.votacionRepo = votacionRepo;
    }

    // OBTENER CRITERIOS DE UNA VOTACIÓN
    public List<VotacionCriterio> obtenerCriteriosPorVotacion(Long idVotacion) {
        return criterioRepo.findByIdVotacion(idVotacion);
    }

    // ASIGNAR CRITERIOS A UNA VOTACIÓN
    @Transactional
    public List<VotacionCriterio> asignarCriterios(Long idVotacion, List<AsignarCriterioDTO> dtos) {
        if (!votacionRepo.existsById(idVotacion)) {
            throw new RuntimeException("Votación no encontrada: " + idVotacion);
        }

        // Validar que los pesos sumen 100%
        double sumaPesos = dtos.stream().mapToDouble(AsignarCriterioDTO::getPeso).sum();
        if (Math.abs(sumaPesos - 100.0) > 0.01) {
            throw new IllegalArgumentException(
                "La suma de pesos debe ser 100%. Actual: " + sumaPesos + "%"
            );
        }

        // Eliminar criterios anteriores de esta votación
        List<VotacionCriterio> anteriores = criterioRepo.findByIdVotacion(idVotacion);
        criterioRepo.deleteAll(anteriores);

        // Guardar los nuevos criterios
        List<VotacionCriterio> nuevos = dtos.stream().map(dto -> {
            String nombre = dto.getNombre() != null ? dto.getNombre() : "Criterio";
            Double valorMin = dto.getValorMin() != null ? dto.getValorMin() : 0.0;
            Double valorMax = dto.getValorMax() != null ? dto.getValorMax() : 10.0;
            return new VotacionCriterio(idVotacion, dto.getIdCriterio(), dto.getPeso());
        }).toList();

        return criterioRepo.saveAll(nuevos);
    }
}