package com.votify.backend.models;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "voto")
public class Voto {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "id_usuario")
    private Long idUsuario; // Quién vota (Auditoría)

    @Column(name = "id_votacion")
    private Long idVotacion; // A que sesión pertenece

    @Column(name = "id_proyecto")
    private Long idProyecto; // Qué proyecto está evaluando

    @Column(name = "id_participante")
    private Long idParticipante; // Necesario para la query de tus compañeros

    private String comentario; // El cuadro de texto de la interfaz

    @Column(name = "fecha_hora")
    private LocalDateTime fechaHora;

    @Column(name = "hash_validacion")
    private String hashValidacion; // Para asegurar que el voto no se altere

    @Column(name = "es_auditable")
    private boolean esAuditable = true;

    @Column(name = "puntuacion")
    private Double puntuacion;



    // --- CONSTRUCTORES ---

    public Voto() {}



    // --- GETTERS Y SETTERS ---

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public Long getIdUsuario() { return idUsuario; }
    public void setIdUsuario(Long idUsuario) { this.idUsuario = idUsuario; }
    
    public Long getIdVotacion() { return idVotacion; }
    public void setIdVotacion(Long idVotacion) { this.idVotacion = idVotacion; }

    public Long getIdProyecto() { return idProyecto; }
    public void setIdProyecto(Long idProyecto) { this.idProyecto = idProyecto; }

    public Long getIdParticipante() { return idParticipante; }
    public void setIdParticipante(Long idParticipante) { this.idParticipante = idParticipante; }

    public String getComentario() { return comentario; }
    public void setComentario(String comentario) { this.comentario = comentario; }

    public LocalDateTime getFechaHora() { return fechaHora; }
    public void setFechaHora(LocalDateTime fechaHora) { this.fechaHora = fechaHora; }

    public String getHashValidacion() { return hashValidacion; }
    public void setHashValidacion(String hashValidacion) { this.hashValidacion = hashValidacion; }

    public boolean getEsAuditable() { return esAuditable; }
    public void setEsAuditable(boolean esAuditable) { this.esAuditable = esAuditable; }

    public Double getPuntuacion() { return puntuacion; }
    public void setPuntuacion(Double puntuacion) { this.puntuacion = puntuacion; }
    
}
