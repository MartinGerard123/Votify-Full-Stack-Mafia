package com.votify.backend.models.dto;

import java.util.List;

public class ProyectoFeedbackDTO {
    private Long idVotacion;
    private String mecanica;
    private Double puntuacionTotal;
    private List<RankingPonderadoDTO.DesgloseCriterioDTO> desgloseCriterios;

    public Long getIdVotacion() { return idVotacion; }
    public void setIdVotacion(Long idVotacion) { this.idVotacion = idVotacion; }

    public String getMecanica() { return mecanica; }
    public void setMecanica(String mecanica) { this.mecanica = mecanica; }

    public Double getPuntuacionTotal() { return puntuacionTotal; }
    public void setPuntuacionTotal(Double puntuacionTotal) { this.puntuacionTotal = puntuacionTotal; }

    public List<RankingPonderadoDTO.DesgloseCriterioDTO> getDesgloseCriterios() { return desgloseCriterios; }
    public void setDesgloseCriterios(List<RankingPonderadoDTO.DesgloseCriterioDTO> desgloseCriterios) { this.desgloseCriterios = desgloseCriterios; }
}