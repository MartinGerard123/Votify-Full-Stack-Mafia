package com.votify.backend.repositories;

import com.votify.backend.models.Premio;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface PremioRepository extends JpaRepository<Premio, Long> {

    List<Premio> findByIdVotacionOrderByOrdenAsc(Long idVotacion);

}