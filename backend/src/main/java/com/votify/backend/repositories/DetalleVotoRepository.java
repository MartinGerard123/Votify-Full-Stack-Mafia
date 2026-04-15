package com.votify.backend.repositories;

import com.votify.backend.models.DetalleVoto;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

@Repository
public interface DetalleVotoRepository extends JpaRepository<DetalleVoto, Long> {

}
