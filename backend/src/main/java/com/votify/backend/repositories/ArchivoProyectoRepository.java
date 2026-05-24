package com.votify.backend.repositories;

import com.votify.backend.models.ArchivoProyecto;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface ArchivoProyectoRepository extends JpaRepository<ArchivoProyecto, Long> {

    // Obtener todos los archivos de un proyecto concreto
    List<ArchivoProyecto> findByProyectoId(Long idProyecto);

    // Eliminar todos los archivos de un proyecto (útil al borrar el proyecto)
    void deleteByProyectoId(Long idProyecto);
}
