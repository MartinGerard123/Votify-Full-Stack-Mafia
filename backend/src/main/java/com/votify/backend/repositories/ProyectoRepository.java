package com.votify.backend.repositories;

import com.votify.backend.models.Proyecto;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface ProyectoRepository extends JpaRepository<Proyecto, Long> {

    // Buscar todos los proyectos de un evento concreto
    List<Proyecto> findByIdEvento(Long idEvento);

    // Buscar solo los proyectos aprobados de un evento (vista pública)
    List<Proyecto> findByIdEventoAndAprobadoTrue(Long idEvento);

}