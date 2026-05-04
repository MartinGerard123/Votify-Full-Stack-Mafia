package com.votify.backend.models;

import jakarta.persistence.*;

@Entity
@Table(name = "votacion_criterio")
public class VotacionCriterio {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "id_votacion")
    private Long idVotacion;

    @Column(name = "id_criterio")
    private Long idCriterio;

    @Column(name = "peso")
    private Double peso;

    // Relación con la tabla criterio para obtener nombre y rango
    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "id_criterio", insertable = false, updatable = false)
    private Criterio criterio;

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

    public Criterio getCriterio() { return criterio; }
    public void setCriterio(Criterio criterio) { this.criterio = criterio; }

    // Métodos helper para acceder a los datos del criterio
    public String getNombre() { return criterio != null ? criterio.getNombre() : ""; }
    public Double getValorMin() { return criterio != null ? criterio.getValorMin() : 0.0; }
    public Double getValorMax() { return criterio != null ? criterio.getValorMax() : 10.0; }
}
