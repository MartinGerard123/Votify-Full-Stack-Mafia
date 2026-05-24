package com.votify.backend.models.dto;

import com.votify.backend.models.ParticipanteEvento;

public class ParticipanteResponseDTO {

    private Long id;
    private Long idUsuario;
    private String nombreUsuario;
    private String emailUsuario;
    private String rol;



    // --- CONSTRUCTORES ---

    public ParticipanteResponseDTO() {}

    public ParticipanteResponseDTO(Long id, Long idUsuario, String nombreUsuario, String emailUsuario, String rol) {
        this.id = id;
        this.idUsuario = idUsuario;
        this.nombreUsuario = nombreUsuario;
        this.emailUsuario = emailUsuario;
        this.rol = rol;
    }

    public static ParticipanteResponseDTO fromParticipanteEvento(ParticipanteEvento participante) {
        return new ParticipanteResponseDTO(
            participante.getId(),
            participante.getUsuario().getId(),
            participante.getUsuario().getNombre(),
            participante.getUsuario().getEmail(),
            participante.getRol().toString()
        );
    }



    // --- GETTERS Y SETTERS ---

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public Long getIdUsuario() { return idUsuario; }
    public void setIdUsuario(Long idUsuario) { this.idUsuario = idUsuario; }

    public String getNombreUsuario() { return nombreUsuario; }
    public void setNombreUsuario(String nombreUsuario) { this.nombreUsuario = nombreUsuario; }

    public String getEmailUsuario() { return emailUsuario; }
    public void setEmailUsuario(String emailUsuario) { this.emailUsuario = emailUsuario; }

    public String getRol() { return rol; }
    public void setRol(String rol) { this.rol = rol; }
}
