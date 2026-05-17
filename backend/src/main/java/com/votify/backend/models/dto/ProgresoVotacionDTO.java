package com.votify.backend.models.dto;

import java.time.LocalDateTime;
import java.util.List;

public class ProgresoVotacionDTO {
    private String estado;
    private LocalDateTime fechaCierre;
    private int participacionTotal;
    private String mecanica;
    private boolean esPopular;
    private boolean esExperta;
    private List<ItemProgresoDTO> rankingPopular;
    private List<ItemProgresoDTO> rankingExperto;

    public ProgresoVotacionDTO() {}

    public String getEstado() { return estado; }
    public void setEstado(String estado) { this.estado = estado; }
    public LocalDateTime getFechaCierre() { return fechaCierre; }
    public void setFechaCierre(LocalDateTime fechaCierre) { this.fechaCierre = fechaCierre; }
    public int getParticipacionTotal() { return participacionTotal; }
    public void setParticipacionTotal(int participacionTotal) { this.participacionTotal = participacionTotal; }
    public String getMecanica() { return mecanica; }
    public void setMecanica(String mecanica) { this.mecanica = mecanica; }
    public boolean isEsPopular() { return esPopular; }
    public void setEsPopular(boolean esPopular) { this.esPopular = esPopular; }
    public boolean isEsExperta() { return esExperta; }
    public void setEsExperta(boolean esExperta) { this.esExperta = esExperta; }
    public List<ItemProgresoDTO> getRankingPopular() { return rankingPopular; }
    public void setRankingPopular(List<ItemProgresoDTO> rankingPopular) { this.rankingPopular = rankingPopular; }
    public List<ItemProgresoDTO> getRankingExperto() { return rankingExperto; }
    public void setRankingExperto(List<ItemProgresoDTO> rankingExperto) { this.rankingExperto = rankingExperto; }
}