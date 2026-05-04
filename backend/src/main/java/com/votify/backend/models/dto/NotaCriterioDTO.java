package com.votify.backend.models.dto;

public class NotaCriterioDTO {

    private Long idCriterio;
    private Double nota;



    // --- CONSTRUCTORES ---

    public NotaCriterioDTO() {}

    public NotaCriterioDTO(Long idCriterio, Double nota) {
        this.idCriterio = idCriterio;
        this.nota = nota;
    }



    // --- GETTERS Y SETTERS ---

    public Long getIdCriterio() { return idCriterio; }
    public void setIdCriterio(Long idCriterio) { this.idCriterio = idCriterio; }

    public Double getNota() { return nota; }
    public void setNota(Double nota) { this.nota = nota; }
}
