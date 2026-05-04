package com.votify.backend.models.dto;

public class VotacionCriterioDetalladoDTO {

    private Long idVotacionCriterio;
    private Long idCriterio;
    private String nombre;
    private Double valorMin;
    private Double valorMax;
    private Double peso;



    // --- CONSTRUCTORES ---

    public VotacionCriterioDetalladoDTO() {}

    public VotacionCriterioDetalladoDTO(Long idVotacionCriterio, Long idCriterio,
                                        String nombre, Double valorMin, Double valorMax, Double peso) {
        this.idVotacionCriterio = idVotacionCriterio;
        this.idCriterio = idCriterio;
        this.nombre = nombre;
        this.valorMin = valorMin;
        this.valorMax = valorMax;
        this.peso = peso;
    }



    // --- GETTERS Y SETTERS ---

    public Long getIdVotacionCriterio() { return idVotacionCriterio; }
    public void setIdVotacionCriterio(Long idVotacionCriterio) { this.idVotacionCriterio = idVotacionCriterio; }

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
