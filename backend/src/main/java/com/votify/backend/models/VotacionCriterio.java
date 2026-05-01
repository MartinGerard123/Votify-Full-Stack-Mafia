package com.votify.backend.models;

import jakarta.persistence.*;

@Entity
@Table(name = "votacion_criterio")
public class VotacionCriterio {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "id_votacion", nullable = false)
    private Long idVotacion;

    @Column(name = "id_criterio", nullable = false)
    private Long idCriterio;

    // Porcentaje del peso de este criterio (0-100)
    @Column(nullable = false)
    private Double peso;



    // --- CONSTRUCTORES ---

    public VotacionCriterio() {}

    public VotacionCriterio(Long idVotacion, Long idCriterio, Double peso) {
        this.idVotacion = idVotacion;
        this.idCriterio = idCriterio;
        this.peso = peso;
    }



    // --- GETTERS Y SETTERS ---

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public Long getIdVotacion() { return idVotacion; }
    public void setIdVotacion(Long idVotacion) { this.idVotacion = idVotacion; }

    public Long getIdCriterio() { return idCriterio; }
    public void setIdCriterio(Long idCriterio) { this.idCriterio = idCriterio; }

    public Double getPeso() { return peso; }
    public void setPeso(Double peso) { this.peso = peso; }
}
