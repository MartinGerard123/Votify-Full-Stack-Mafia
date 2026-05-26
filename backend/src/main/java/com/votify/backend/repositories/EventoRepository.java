package com.votify.backend.repositories;

import com.votify.backend.models.Evento;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

@Repository
public interface EventoRepository extends JpaRepository<Evento, Long> {

    @Modifying
    @Query(value = "DELETE FROM detalle_voto_multicriterio WHERE id_voto IN (SELECT v.id FROM voto v JOIN votacion vt ON v.id_votacion = vt.id WHERE vt.id_evento = :idEvento)", nativeQuery = true)
    void deleteDetalleVotoMulticriterioPorEvento(@Param("idEvento") Long idEvento);

    @Modifying
    @Query(value = "DELETE FROM detalle_voto WHERE id_voto IN (SELECT v.id FROM voto v JOIN votacion vt ON v.id_votacion = vt.id WHERE vt.id_evento = :idEvento)", nativeQuery = true)
    void deleteDetalleVotoPorEvento(@Param("idEvento") Long idEvento);

    @Modifying
    @Query(value = "DELETE FROM voto WHERE id_votacion IN (SELECT id FROM votacion WHERE id_evento = :idEvento)", nativeQuery = true)
    void deleteVotosPorEvento(@Param("idEvento") Long idEvento);

    @Modifying
    @Query(value = "DELETE FROM ganador_manual WHERE id_votacion IN (SELECT id FROM votacion WHERE id_evento = :idEvento) OR id_proyecto IN (SELECT id FROM proyecto WHERE id_evento = :idEvento)", nativeQuery = true)
    void deleteGanadoresManualesPorEvento(@Param("idEvento") Long idEvento);

    @Modifying
    @Query(value = "DELETE FROM premio WHERE id_votacion IN (SELECT id FROM votacion WHERE id_evento = :idEvento)", nativeQuery = true)
    void deletePremiosPorEvento(@Param("idEvento") Long idEvento);

    @Modifying
    @Query(value = "DELETE FROM votacion_criterio WHERE id_votacion IN (SELECT id FROM votacion WHERE id_evento = :idEvento)", nativeQuery = true)
    void deleteVotacionCriteriosPorEvento(@Param("idEvento") Long idEvento);

    @Modifying
    @Query(value = "DELETE FROM criterio WHERE id_votacion IN (SELECT id FROM votacion WHERE id_evento = :idEvento)", nativeQuery = true)
    void deleteCriteriosPorEvento(@Param("idEvento") Long idEvento);

    @Modifying
    @Query(value = "DELETE FROM votacion WHERE id_evento = :idEvento", nativeQuery = true)
    void deleteVotacionesPorEvento(@Param("idEvento") Long idEvento);

    @Modifying
    @Query(value = "DELETE FROM archivo_proyecto WHERE id_proyecto IN (SELECT id FROM proyecto WHERE id_evento = :idEvento)", nativeQuery = true)
    void deleteArchivosPorEvento(@Param("idEvento") Long idEvento);

    @Modifying
    @Query(value = "DELETE FROM proyecto_usuario WHERE id_proyecto IN (SELECT id FROM proyecto WHERE id_evento = :idEvento)", nativeQuery = true)
    void deleteProyectoUsuariosPorEvento(@Param("idEvento") Long idEvento);

    @Modifying
    @Query(value = "DELETE FROM nota_participante WHERE id_proyecto IN (SELECT id FROM proyecto WHERE id_evento = :idEvento)", nativeQuery = true)
    void deleteNotasParticipantesPorEvento(@Param("idEvento") Long idEvento);

    @Modifying
    @Query(value = "DELETE FROM evento_proyecto WHERE id_evento = :idEvento OR id_proyecto IN (SELECT id FROM proyecto WHERE id_evento = :idEvento)", nativeQuery = true)
    void deleteEventoProyectosPorEvento(@Param("idEvento") Long idEvento);

    @Modifying
    @Query(value = "DELETE FROM proyecto WHERE id_evento = :idEvento", nativeQuery = true)
    void deleteProyectosPorEvento(@Param("idEvento") Long idEvento);

    @Modifying
    @Query(value = "DELETE FROM participante_evento WHERE id_evento = :idEvento", nativeQuery = true)
    void deleteParticipantesPorEvento(@Param("idEvento") Long idEvento);

    @Modifying
    @Query(value = "DELETE FROM categoria WHERE id_evento = :idEvento", nativeQuery = true)
    void deleteCategoriasPorEvento(@Param("idEvento") Long idEvento);
}
