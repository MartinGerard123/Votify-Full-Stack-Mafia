package com.votify.backend.models.dto;

public class AsignarCriterioDTO {
    private Long idCriterio;      // null si es criterio personalizado
    private String nombre;         // si es personalizado
    private Double valorMin;
    private Double valorMax;
    private Double peso;

    public Long getIdCriterio() { return idCriterio; }
    public void setIdCriterio(Long idCriterio) { this.idCriterio = idCriterio; }

    public String getNombre() { return nombre; }
    public void setNombre(String nombre) { this.nombre = nombre; }

    public Double getValorMin() { return valorMin; }
    public void setValorMin(Double valorMin) { this.valorMin = valorMin; }

    public Double getValorMax() { return valorMax; }
    public void setValorMax(Double valorMax) { this.valorMax = valorMax; }

    public Double getPeso() { return peso; }
    public void setPeso(Double peso) { this.peso = peso; }
}