package com.votify.backend.repositories;

import com.votify.backend.models.GanadorManual;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface GanadorManualRepository extends JpaRepository<GanadorManual, Long> {

    List<GanadorManual> findByIdVotacionOrderByPosicionAsc(Long idVotacion);

    Optional<GanadorManual> findByIdVotacionAndPosicion(Long idVotacion, Integer posicion);

    Optional<GanadorManual> findByIdVotacionAndIdProyecto(Long idVotacion, Long idProyecto);

    boolean existsByIdVotacion(Long idVotacion);

    void deleteByIdVotacion(Long idVotacion);
}