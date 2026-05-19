package com.votify.backend.models.dto;

import java.util.List;

public class ProyectoFeedbackDTO {
    private Long idVotacion;
    private String mecanica;
    private Double puntuacionTotal;
    private List<RankingPonderadoDTO.DesgloseCriterioDTO> desgloseCriterios;
    private Integer totalVotantes;
    private String mejorCriterio;
    private String peorCriterio;

    public Long getIdVotacion() { return idVotacion; }
    public void setIdVotacion(Long idVotacion) { this.idVotacion = idVotacion; }

    public String getMecanica() { return mecanica; }
    public void setMecanica(String mecanica) { this.mecanica = mecanica; }

    public Double getPuntuacionTotal() { return puntuacionTotal; }
    public void setPuntuacionTotal(Double puntuacionTotal) { this.puntuacionTotal = puntuacionTotal; }

    public List<RankingPonderadoDTO.DesgloseCriterioDTO> getDesgloseCriterios() { return desgloseCriterios; }
    public void setDesgloseCriterios(List<RankingPonderadoDTO.DesgloseCriterioDTO> desgloseCriterios) { this.desgloseCriterios = desgloseCriterios; }

    public Integer getTotalVotantes() { return totalVotantes; }
    public void setTotalVotantes(Integer totalVotantes) { this.totalVotantes = totalVotantes; }

    public String getMejorCriterio() { return mejorCriterio; }
    public void setMejorCriterio(String mejorCriterio) { this.mejorCriterio = mejorCriterio; }

    public String getPeorCriterio() { return peorCriterio; }
    public void setPeorCriterio(String peorCriterio) { this.peorCriterio = peorCriterio; }
}