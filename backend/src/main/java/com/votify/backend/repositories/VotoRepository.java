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

    @Query(value = "SELECT p.id AS idProyecto, p.titulo AS tituloProyecto, SUM(dv.valor_numerico) AS puntuacionTotal " +
               "FROM voto v " +
               "JOIN proyecto p ON v.id_proyecto = p.id " +
               "JOIN detalle_voto dv ON dv.id_voto = v.id " +
               "WHERE v.id_votacion = :idVotacion " +
               "GROUP BY p.id, p.titulo " +
               "ORDER BY puntuacionTotal DESC", 
       nativeQuery = true)
List<Object[]> obtenerRankingSimplificadoRaw(@Param("idVotacion") Long idVotacion);

    @Query(value = "SELECT id_participante, comentario FROM voto WHERE id_proyecto = :idProyecto AND comentario IS NOT NULL AND comentario <> ''", nativeQuery = true)
    List<Object[]> findComentariosByIdProyecto(@Param("idProyecto") Long idProyecto);
}
