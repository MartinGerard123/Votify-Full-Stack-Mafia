package com.votify.backend.models.dto;

import java.util.List;

public class VotoMulticriterioDTO {
    private Long idUsuario;
    private Long idVotacion;
    private Long idProyecto;
    private String comentario;
    private List<NotaCriterioDTO> notas;

    public Long getIdUsuario() { return idUsuario; }
    public void setIdUsuario(Long idUsuario) { this.idUsuario = idUsuario; }

    public Long getIdVotacion() { return idVotacion; }
    public void setIdVotacion(Long idVotacion) { this.idVotacion = idVotacion; }

    public Long getIdProyecto() { return idProyecto; }
    public void setIdProyecto(Long idProyecto) { this.idProyecto = idProyecto; }

    public String getComentario() { return comentario; }
    public void setComentario(String comentario) { this.comentario = comentario; }

    public List<NotaCriterioDTO> getNotas() { return notas; }
    public void setNotas(List<NotaCriterioDTO> notas) { this.notas = notas; }

    public static class NotaCriterioDTO {
        private Long idCriterio;
        private Double nota;

        public Long getIdCriterio() { return idCriterio; }
        public void setIdCriterio(Long idCriterio) { this.idCriterio = idCriterio; }

        public Double getNota() { return nota; }
        public void setNota(Double nota) { this.nota = nota; }
    }
}