package com.votify.backend.models.dto;

public class ComentarioDTO {

    private String categoria;
    private String comentario;

    public ComentarioDTO(String categoria, String comentario) {
        this.categoria = categoria;
        this.comentario = comentario;
    }

    public String getCategoria() { return categoria; }
    public void setCategoria(String categoria) { this.categoria = categoria; }

    public String getComentario() { return comentario; }
    public void setComentario(String comentario) { this.comentario = comentario; }

}
