package com.votify.backend.models.dto;

public class CriterioAsignacionDTO {

    private Long idCriterio;   // null si es un criterio personalizado nuevo
    private String nombre;     // solo para criterio personalizado
    private Double valorMin;   // solo para criterio personalizado
    private Double valorMax;   // solo para criterio personalizado
    private Double peso;       // porcentaje de peso (0-100)



    // --- CONSTRUCTORES ---

    public CriterioAsignacionDTO() {}



    // --- GETTERS Y SETTERS ---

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
