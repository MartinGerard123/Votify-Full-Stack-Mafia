package com.votify.backend.models.dto;

public class VotoSimpleDTO {
    private Long idProyecto;
    private Double puntuacion;
    private String comentario;



    // --- CONSTRUCTORES ---

    public VotoSimpleDTO() {}

    public VotoSimpleDTO(Long idProyecto, Double puntuacion, String comentario) {
        this.idProyecto = idProyecto;
        this.puntuacion = puntuacion;
        this.comentario = comentario;
    }


    
    // --- GETTERS Y SETTERS ---

    public Long getIdProyecto() { return idProyecto; }
    public void setIdProyecto(Long idProyecto) { this.idProyecto = idProyecto; }

    public Double getPuntuacion() { return puntuacion; }
    public void setPuntuacion(Double puntuacion) { this.puntuacion = puntuacion; }

    public String getComentario() { return comentario; }
    public void setComentario(String comentario) { this.comentario = comentario; }
}