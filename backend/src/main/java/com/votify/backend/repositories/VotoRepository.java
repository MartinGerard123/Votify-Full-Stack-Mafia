package com.votify.backend.repositories;

import com.votify.backend.models.Voto;
import com.votify.backend.models.dto.RankingDTO;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;
import java.util.Optional;

import java.util.List;

@Repository
public interface VotoRepository extends JpaRepository<Voto, Long> {

        Optional<Voto> findByIdUsuarioAndIdProyectoAndIdVotacion(Long idUsuario, Long idProyecto, Long idVotacion);

        @Query(value = "SELECT p.id AS idProyecto, p.titulo AS tituloProyecto, COUNT(v.id) AS puntuacionTotal " +
                "FROM proyecto p " +
                "LEFT JOIN voto v ON v.id_proyecto = p.id " +
                "WHERE p.id_evento = (SELECT id_evento FROM votacion WHERE id = :idVotacion) " +
                "AND (v.id_votacion = :idVotacion OR v.id_votacion IS NULL) " +
                "GROUP BY p.id, p.titulo " +
                "ORDER BY puntuacionTotal DESC", 
        nativeQuery = true)
        List<Object[]> obtenerRankingSimplificadoRaw(@Param("idVotacion") Long idVotacion);
        // Esta consulta hace el JOIN entre Voto, Proyecto y DetalleVoto,
        // suma los valores numéricos y los ordena de mayor a menor.
        @Query("SELECT new com.votify.backend.models.dto.RankingDTO(p.id, p.titulo, COALESCE(SUM(dv.valorNumerico), 0.0)) " +
            "FROM Voto v " +
            "JOIN Proyecto p ON v.idProyecto = p.id " +
            "LEFT JOIN DetalleVoto dv ON dv.idVoto = v.id " +
            "WHERE v.idVotacion = :idVotacion " +
            "GROUP BY p.id, p.titulo " +
            "ORDER BY COALESCE(SUM(dv.valorNumerico), 0.0) DESC")
        List<RankingDTO> obtenerRankingSimplificado(@Param("idVotacion") Long idVotacion);

        @Query(value = """
            SELECT id_usuario, comentario
            FROM voto
            WHERE id_proyecto = :idProyecto
            AND comentario IS NOT NULL
            AND TRIM(comentario) <> ''
            """, nativeQuery = true)
        List<Object[]> findComentariosByIdProyecto(@Param("idProyecto") Long idProyecto);

        @Query("SELECT COALESCE(SUM(dv.valorNumerico), 0.0) " +
               "FROM Voto v " +
               "JOIN DetalleVoto dv ON dv.idVoto = v.id " +
               "WHERE v.idUsuario = :idUsuario AND v.idVotacion = :idVotacion")
        Double sumarPuntosRepartoPorUsuarioYVotacion(@Param("idUsuario") Long idUsuario, @Param("idVotacion") Long idVotacion);
}

/*La anotación @Query nos permite escribir SQL adaptado a Java (JPQL).
 En lugar de procesar miles de votos en la memoria de Java (lo cual haría 
 la app muy lenta), le decimos a la base de datos: "Súmame la columna valor_numerico 
 agrupada por proyecto, y devuélvemelo ya ordenado de mayor a menor*/

 /*¿Qué estamos ordenando de mayor a menor? los proyectos participantes...Los estamos 
 ordenando basándonos en la cantidad de puntos que recibieron.
El proyecto con mayor puntuación (ej. 150 puntos) va de número 1 en la lista (el ganador).
El proyecto con menor puntuación (ej. 20 puntos) va al fondo de la lista. */

//esta es la unica clase del Controller-servicio-DTO-repositorio que tiene la consulta SQL
//y accede a la base de datos
