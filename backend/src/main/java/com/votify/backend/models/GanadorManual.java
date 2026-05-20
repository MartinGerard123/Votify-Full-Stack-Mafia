package com.votify.backend.models;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "ganador_manual")
public class GanadorManual {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "id_votacion", nullable = false)
    private Long idVotacion;

    @Column(name = "id_proyecto", nullable = false)
    private Long idProyecto;

    @Column(name = "posicion", nullable = false)
    private Integer posicion;

    @Column(name = "asignado_por", nullable = false)
    private Long asignadoPor;

    @Column(name = "fecha_asignacion")
    private LocalDateTime fechaAsignacion;

    @Column(name = "justificacion")
    private String justificacion;

    public GanadorManual() {}

    public Long getId() { return id; }
    public Long getIdVotacion() { return idVotacion; }
    public void setIdVotacion(Long idVotacion) { this.idVotacion = idVotacion; }
    public Long getIdProyecto() { return idProyecto; }
    public void setIdProyecto(Long idProyecto) { this.idProyecto = idProyecto; }
    public Integer getPosicion() { return posicion; }
    public void setPosicion(Integer posicion) { this.posicion = posicion; }
    public Long getAsignadoPor() { return asignadoPor; }
    public void setAsignadoPor(Long asignadoPor) { this.asignadoPor = asignadoPor; }
    public LocalDateTime getFechaAsignacion() { return fechaAsignacion; }
    public void setFechaAsignacion(LocalDateTime f) { this.fechaAsignacion = f; }
    public String getJustificacion() { return justificacion; }
    public void setJustificacion(String justificacion) { this.justificacion = justificacion; }
}