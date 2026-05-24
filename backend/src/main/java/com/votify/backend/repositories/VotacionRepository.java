package com.votify.backend.repositories;

import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import com.votify.backend.models.Votacion;

@Repository
public interface VotacionRepository extends JpaRepository<Votacion, Long> {
   
    List<Votacion> findByIdEvento(Long idEvento);


    @Query("SELECT v.idProyecto FROM Voto v WHERE v.idUsuario = :idUsuario AND v.idVotacion = :idVotacion")
    List<Long> obtenerProyectosVotadosPorUsuarioYVotacion(Long idUsuario, Long idVotacion);
            
    
}