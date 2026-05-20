package com.votify.backend.models.dto;

public class AsignarGanadorDTO {

    private Long idProyecto;
    private Integer posicion;
    private Long asignadoPor;
    private String justificacion;

    public AsignarGanadorDTO() {}

    public Long getIdProyecto() { return idProyecto; }
    public void setIdProyecto(Long idProyecto) { this.idProyecto = idProyecto; }
    public Integer getPosicion() { return posicion; }
    public void setPosicion(Integer posicion) { this.posicion = posicion; }
    public Long getAsignadoPor() { return asignadoPor; }
    public void setAsignadoPor(Long asignadoPor) { this.asignadoPor = asignadoPor; }
    public String getJustificacion() { return justificacion; }
    public void setJustificacion(String justificacion) { this.justificacion = justificacion; }
}