package com.votify.backend.models.dto;

public class VotoRequestDTO {
    private Long idUsuario;
    private Long idVotacion;
    private Long idProyecto;
    private Long idParticipante;
    private Double puntuacion;
    private String comentario;

    

    // --- GETTERS Y SETTERS ---
    
    public Long getIdUsuario() { return idUsuario;}
    public Long getIdVotacion() { return idVotacion;}
    public Long getIdProyecto() { return idProyecto;}
    public Long getIdParticipante() { return idParticipante;}
    public Double getPuntuacion() { return puntuacion;}
    public String getComentario() { return comentario;}

    public void setIdUsuario(Long idUsuario) { this.idUsuario = idUsuario;}
    public void setIdVotacion(Long idVotacion) { this.idVotacion = idVotacion;}
    public void setIdProyecto(Long idProyecto) { this.idProyecto = idProyecto;}
    public void setIdParticipante(Long idParticipante) { this.idParticipante = idParticipante;}
    public void setPuntuacion(Double puntuacion) { this.puntuacion = puntuacion;}
    public void setComentario(String comentario) { this.comentario = comentario;}
}