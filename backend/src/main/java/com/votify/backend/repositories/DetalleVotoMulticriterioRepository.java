package com.votify.backend.repositories;

import com.votify.backend.models.DetalleVotoMulticriterio;
import com.votify.backend.models.Rol;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface DetalleVotoMulticriterioRepository extends JpaRepository<DetalleVotoMulticriterio, Long> {

    @Query(value = """
        SELECT AVG(dvm.nota)
        FROM detalle_voto_multicriterio dvm
        JOIN voto v ON v.id = dvm.id_voto
        WHERE v.id_proyecto = :idProyecto
          AND v.id_votacion = :idVotacion
          AND dvm.id_criterio = :idCriterio
        """, nativeQuery = true)
    Double promedioNotaPorProyectoYCriterio(
        @Param("idProyecto") Long idProyecto,
        @Param("idVotacion") Long idVotacion,
        @Param("idCriterio") Long idCriterio
    );

    @Query("SELECT AVG(dvm.nota) " +
           "FROM DetalleVotoMulticriterio dvm " +
           "JOIN Voto v ON v.id = dvm.idVoto " +
           "JOIN Proyecto p ON p.id = v.idProyecto " +
           "JOIN ParticipanteEvento pe ON pe.usuario.id = v.idUsuario AND pe.evento.id = p.idEvento " +
           "WHERE v.idProyecto = :idProyecto " +
           "AND v.idVotacion = :idVotacion " +
           "AND dvm.idCriterio = :idCriterio " +
           "AND pe.rol IN :roles")
    Double promedioNotaPorProyectoYCriterioYRoles(
        @Param("idProyecto") Long idProyecto,
        @Param("idVotacion") Long idVotacion,
        @Param("idCriterio") Long idCriterio,
        @Param("roles") List<Rol> roles
    );

    @Query(value = """
        SELECT DISTINCT v.id_proyecto
        FROM voto v
        JOIN detalle_voto_multicriterio dvm ON dvm.id_voto = v.id
        WHERE v.id_votacion = :idVotacion
        """, nativeQuery = true)
    List<Long> findProyectosConVotosMulticriterio(@Param("idVotacion") Long idVotacion);
}