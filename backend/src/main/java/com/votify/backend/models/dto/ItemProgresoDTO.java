package com.votify.backend.models.dto;

public class ItemProgresoDTO {
    private Long idProyecto;
    private String nombreProyecto;
    private Double valor;

    public ItemProgresoDTO() {}

    public ItemProgresoDTO(Long idProyecto, String nombreProyecto, Double valor) {
        this.idProyecto = idProyecto;
        this.nombreProyecto = nombreProyecto;
        this.valor = valor;
    }

    public Long getIdProyecto() { return idProyecto; }
    public void setIdProyecto(Long idProyecto) { this.idProyecto = idProyecto; }
    public String getNombreProyecto() { return nombreProyecto; }
    public void setNombreProyecto(String nombreProyecto) { this.nombreProyecto = nombreProyecto; }
    public Double getValor() { return valor; }
    public void setValor(Double valor) { this.valor = valor; }
}