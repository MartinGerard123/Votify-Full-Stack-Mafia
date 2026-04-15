package com.votify.backend.models.dto;

public class ComentarioDTO {

    private String evaluador;
    private String comentario;

    // --- CONSTRUCTORES ---

    public ComentarioDTO(String evaluador, String comentario) {
        this.evaluador = evaluador;
        this.comentario = comentario;
    }

    // --- GETTERS Y SETTERS ---

    public String getEvaluador() { return evaluador; }
    public void setEvaluador(String evaluador) { this.evaluador = evaluador; }

    public String getComentario() { return comentario; }
    public void setComentario(String comentario) { this.comentario = comentario; }

}
