package com.votify.backend.models.dto;

public class RankingDTO {

    private Long idProyecto;
    private String tituloProyecto;
    private Double puntuacionTotal;

    // --- CONSTRUCTORES ---

    public RankingDTO(Long idProyecto, String tituloProyecto, Double puntuacionTotal) {
        this.idProyecto = idProyecto;
        this.tituloProyecto = tituloProyecto;
        this.puntuacionTotal = puntuacionTotal;
    }

    // --- GETTERS Y SETTERS ---

    public Long getIdProyecto() { return idProyecto; }
    public void setIdProyecto(Long idProyecto) { this.idProyecto = idProyecto; }

    public String getTituloProyecto() { return tituloProyecto; }
    public void setTituloProyecto(String tituloProyecto) { this.tituloProyecto = tituloProyecto; }

    public Double getPuntuacionTotal() { return puntuacionTotal; }
    public void setPuntuacionTotal(Double puntuacionTotal) { this.puntuacionTotal = puntuacionTotal; }
}

