package com.votify.backend.repositories;

import com.votify.backend.models.Premio;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface PremioRepository extends JpaRepository<Premio, Long> {

    // Obtener todos los premios de una categoría, ordenados por importancia
    List<Premio> findByCategoriaIdOrderByOrdenAsc(Long idCategoria);

}