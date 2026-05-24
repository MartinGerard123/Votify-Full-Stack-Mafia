package com.votify.backend.models.dto;

import java.time.LocalDateTime;

public class GanadorManualDTO {

    private Long id;
    private Long idVotacion;
    private Long idProyecto;
    private String nombreProyecto;
    private Integer posicion;
    private Long asignadoPor;
    private LocalDateTime fechaAsignacion;
    private String justificacion;

    public GanadorManualDTO() {}

    public GanadorManualDTO(Long id, Long idVotacion, Long idProyecto, String nombreProyecto,
                             Integer posicion, Long asignadoPor,
                             LocalDateTime fechaAsignacion, String justificacion) {
        this.id = id;
        this.idVotacion = idVotacion;
        this.idProyecto = idProyecto;
        this.nombreProyecto = nombreProyecto;
        this.posicion = posicion;
        this.asignadoPor = asignadoPor;
        this.fechaAsignacion = fechaAsignacion;
        this.justificacion = justificacion;
    }

    public Long getId() { return id; }
    public Long getIdVotacion() { return idVotacion; }
    public Long getIdProyecto() { return idProyecto; }
    public String getNombreProyecto() { return nombreProyecto; }
    public Integer getPosicion() { return posicion; }
    public Long getAsignadoPor() { return asignadoPor; }
    public LocalDateTime getFechaAsignacion() { return fechaAsignacion; }
    public String getJustificacion() { return justificacion; }
    public void setId(Long id) { this.id = id; }
    public void setIdVotacion(Long idVotacion) { this.idVotacion = idVotacion; }
    public void setIdProyecto(Long idProyecto) { this.idProyecto = idProyecto; }
    public void setNombreProyecto(String nombreProyecto) { this.nombreProyecto = nombreProyecto; }
    public void setPosicion(Integer posicion) { this.posicion = posicion; }
    public void setAsignadoPor(Long asignadoPor) { this.asignadoPor = asignadoPor; }
    public void setFechaAsignacion(LocalDateTime fechaAsignacion) { this.fechaAsignacion = fechaAsignacion; }
    public void setJustificacion(String justificacion) { this.justificacion = justificacion; }
}