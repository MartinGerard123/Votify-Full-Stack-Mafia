package com.votify.backend.models.dto;

import java.time.LocalDateTime;
import java.util.List;

public class ProgresoVotacionDTO {
    private String estado;
    private LocalDateTime fechaCierre;
    private int participacionTotal;
    private String mecanica;
    private List<ItemProgresoDTO> ranking;

    public ProgresoVotacionDTO() {}

    public String getEstado() { return estado; }
    public void setEstado(String estado) { this.estado = estado; }
    public LocalDateTime getFechaCierre() { return fechaCierre; }
    public void setFechaCierre(LocalDateTime fechaCierre) { this.fechaCierre = fechaCierre; }
    public int getParticipacionTotal() { return participacionTotal; }
    public void setParticipacionTotal(int participacionTotal) { this.participacionTotal = participacionTotal; }
    public String getMecanica() { return mecanica; }
    public void setMecanica(String mecanica) { this.mecanica = mecanica; }
    public List<ItemProgresoDTO> getRanking() { return ranking; }
    public void setRanking(List<ItemProgresoDTO> ranking) { this.ranking = ranking; }
}