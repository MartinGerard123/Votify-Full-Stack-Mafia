package com.votify.backend.repositories;

import com.votify.backend.models.Votacion;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import java.util.List;

@Repository
public interface VotacionRepository extends JpaRepository<Votacion, Long> {
   
    List<Votacion> findByIdEvento(Long idEvento);
    
}