package com.votify.backend.repositories;

import com.votify.backend.models.VotacionCriterio;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;
import java.util.List;

@Repository
public interface VotacionCriterioRepository extends JpaRepository<VotacionCriterio, Long> {

    List<VotacionCriterio> findByIdVotacion(Long idVotacion);

    @Transactional
    void deleteByIdVotacion(Long idVotacion);
}
