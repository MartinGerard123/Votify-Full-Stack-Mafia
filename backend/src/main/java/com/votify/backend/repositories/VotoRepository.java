package com.votify.backend.repositories;

import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import com.votify.backend.models.Voto;
import com.votify.backend.models.dto.RankingDTO;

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

        @Query("SELECT new com.votify.backend.models.dto.RankingDTO(p.id, p.titulo, COALESCE(SUM(dv.valorNumerico), 0.0)) " +
            "FROM Voto v " +
            "JOIN Proyecto p ON v.idProyecto = p.id " +
            "LEFT JOIN DetalleVoto dv ON dv.idVoto = v.id " +
            "WHERE v.idVotacion = :idVotacion " +
            "GROUP BY p.id, p.titulo " +
            "ORDER BY COALESCE(SUM(dv.valorNumerico), 0.0) DESC")
        List<RankingDTO> obtenerRankingSimplificado(@Param("idVotacion") Long idVotacion);

    @Query("SELECT new com.votify.backend.models.dto.RankingDTO(p.id, p.titulo, COALESCE(AVG(dv.valorNumerico), 0.0)) " +
        "FROM Voto v " +
        "JOIN Proyecto p ON v.idProyecto = p.id " +
        "LEFT JOIN DetalleVoto dv ON dv.idVoto = v.id " +
        "WHERE v.idVotacion = :idVotacion " +
        "GROUP BY p.id, p.titulo " +
        "ORDER BY COALESCE(AVG(dv.valorNumerico), 0.0) DESC")
    List<RankingDTO> obtenerRankingPromedio(@Param("idVotacion") Long idVotacion);

    @Query("SELECT new com.votify.backend.models.dto.RankingDTO(p.id, p.titulo, COALESCE(SUM(dv.valorNumerico), 0.0)) " +
        "FROM Voto v " +
        "JOIN Proyecto p ON v.idProyecto = p.id " +
        "LEFT JOIN DetalleVoto dv ON dv.idVoto = v.id " +
        "JOIN ParticipanteEvento pe ON pe.usuario.id = v.idUsuario AND pe.evento.id = p.idEvento " +
        "WHERE v.idVotacion = :idVotacion AND pe.rol IN :roles " +
        "GROUP BY p.id, p.titulo " +
        "ORDER BY COALESCE(SUM(dv.valorNumerico), 0.0) DESC")
    List<RankingDTO> obtenerRankingPorRoles(@Param("idVotacion") Long idVotacion, @Param("roles") List<com.votify.backend.models.Rol> roles);

    @Query("SELECT new com.votify.backend.models.dto.RankingDTO(p.id, p.titulo, COALESCE(AVG(dv.valorNumerico), 0.0)) " +
        "FROM Voto v " +
        "JOIN Proyecto p ON v.idProyecto = p.id " +
        "LEFT JOIN DetalleVoto dv ON dv.idVoto = v.id " +
        "JOIN ParticipanteEvento pe ON pe.usuario.id = v.idUsuario AND pe.evento.id = p.idEvento " +
        "WHERE v.idVotacion = :idVotacion AND pe.rol IN :roles " +
        "GROUP BY p.id, p.titulo " +
        "ORDER BY COALESCE(AVG(dv.valorNumerico), 0.0) DESC")
    List<RankingDTO> obtenerRankingPromedioPorRoles(@Param("idVotacion") Long idVotacion, @Param("roles") List<com.votify.backend.models.Rol> roles);

        @Query(value = """
            SELECT vt.nombre, v.comentario
            FROM voto v
            JOIN votacion vt ON v.id_votacion = vt.id
            WHERE v.id_proyecto = :idProyecto
            AND v.comentario IS NOT NULL
            AND TRIM(v.comentario) <> ''
            """, nativeQuery = true)
        List<Object[]> findComentariosByIdProyecto(@Param("idProyecto") Long idProyecto);

        @Query("SELECT COALESCE(SUM(dv.valorNumerico), 0.0) " +
               "FROM Voto v " +
               "JOIN DetalleVoto dv ON dv.idVoto = v.id " +
               "WHERE v.idUsuario = :idUsuario AND v.idVotacion = :idVotacion")
        Double sumarPuntosRepartoPorUsuarioYVotacion(@Param("idUsuario") Long idUsuario, @Param("idVotacion") Long idVotacion);

    @Query("SELECT COUNT(DISTINCT v.idUsuario) FROM Voto v WHERE v.idVotacion = :idVotacion")
    int contarParticipacionPorVotacion(@Param("idVotacion") Long idVotacion);

    @Query("SELECT COUNT(DISTINCT v.idUsuario) FROM Voto v WHERE v.idProyecto = :idProyecto AND v.idVotacion = :idVotacion")
    int contarVotantesPorProyectoYVotacion(@Param("idProyecto") Long idProyecto, @Param("idVotacion") Long idVotacion);

    @Query("SELECT v.puntuacion FROM Voto v WHERE v.idUsuario = :idUsuario AND v.idVotacion = :idVotacion AND v.puntuacion IS NOT NULL")
    List<Double> obtenerPuntuacionesEmitidasPorUsuarioYVotacion(@Param("idUsuario") Long idUsuario, @Param("idVotacion") Long idVotacion);
}
