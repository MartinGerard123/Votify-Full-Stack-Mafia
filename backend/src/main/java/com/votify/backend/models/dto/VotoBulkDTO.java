package com.votify.backend.models.dto;

import java.util.List;

public class VotoBulkDTO {

    private Long idUsuario;
    private Long idVotacion;
    private List<VotoSimpleDTO> votos;



    // --- CONSTRUCTORES ---
    public VotoBulkDTO() {}

    public VotoBulkDTO(Long idUsuario, Long idVotacion, List<VotoSimpleDTO> votos) {
        this.idUsuario = idUsuario;
        this.idVotacion = idVotacion;
        this.votos = votos;
    }



    // --- GETTERS Y SETTERS ---

    public Long getIdUsuario() { return idUsuario; }
    public void setIdUsuario(Long idUsuario) { this.idUsuario = idUsuario; }

    public Long getIdVotacion() { return idVotacion; }
    public void setIdVotacion(Long idVotacion) { this.idVotacion = idVotacion; }

    public List<VotoSimpleDTO> getVotos() { return votos; }
    public void setVotos(List<VotoSimpleDTO> votos) { this.votos = votos; }

}