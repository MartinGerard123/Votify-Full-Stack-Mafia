package com.votify.backend.models;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "voto")
public class Voto {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "id_votacion")
    private Long idVotacion;

    @Column(name = "id_proyecto")
    private Long idProyecto;

    @Column(name = "id_participante")
    private Long idParticipante;

    @Column(name = "creado_en")
    private LocalDateTime creadoEn;

    @Column(name = "comentario", length = 2000)
    private String comentario;

    // Constructores
    public Voto() {}

    public Voto(Long idVotacion, Long idProyecto, Long idParticipante) {
        this.idVotacion = idVotacion;
        this.idProyecto = idProyecto;
        this.idParticipante = idParticipante;
        this.creadoEn = LocalDateTime.now();
    }

    // Getters y Setters
    public Long getId() {
        return id;
    }

    public void setId(Long id) {
        this.id = id;
    }

    public Long getIdVotacion() {
        return idVotacion;
    }

    public void setIdVotacion(Long idVotacion) {
        this.idVotacion = idVotacion;
    }

    public Long getIdProyecto() {
        return idProyecto;
    }

    public void setIdProyecto(Long idProyecto) {
        this.idProyecto = idProyecto;
    }

    public Long getIdParticipante() {
        return idParticipante;
    }

    public void setIdParticipante(Long idParticipante) {
        this.idParticipante = idParticipante;
    }

    public LocalDateTime getCreadoEn() {
        return creadoEn;
    }



    public void setCreadoEn(LocalDateTime creadoEn) {
        this.creadoEn = creadoEn;
    }

    public String getComentario() { return comentario; }
    public void setComentario(String comentario) { this.comentario = comentario; }
}
