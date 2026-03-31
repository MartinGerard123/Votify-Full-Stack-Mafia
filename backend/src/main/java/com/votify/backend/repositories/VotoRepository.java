package com.votify.backend.repositories;

import com.votify.backend.models.Voto;
import com.votify.backend.models.dto.RankingDTO;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;
import java.util.List;

@Repository
public interface VotoRepository extends JpaRepository<Voto, Long> {

    @Query("SELECT new com.votify.backend.models.dto.RankingDTO(p.id, p.titulo, SUM(dv.valorNumerico)) " +
           "FROM Voto v " +
           "JOIN Proyecto p ON v.idProyecto = p.id " +
           "JOIN DetalleVoto dv ON dv.idVoto = v.id " +
           "WHERE v.idVotacion = :idVotacion " +
           "GROUP BY p.id, p.titulo " +
           "ORDER BY SUM(dv.valorNumerico) DESC")
    List<RankingDTO> obtenerRankingSimplificado(@Param("idVotacion") Long idVotacion);

    @Query(value = "SELECT id_participante, comentario FROM voto WHERE id_proyecto = :idProyecto AND comentario IS NOT NULL AND comentario <> ''", nativeQuery = true)
    List<Object[]> findComentariosByIdProyecto(@Param("idProyecto") Long idProyecto);
}
