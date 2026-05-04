package com.votify.backend.repositories;

import com.votify.backend.models.VotoCriterioDetalle;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

@Repository
public interface VotoCriterioDetalleRepository extends JpaRepository<VotoCriterioDetalle, Long> {
}
