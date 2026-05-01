package com.votify.backend.models;

import jakarta.persistence.*;

@Entity
@Table(name = "detalle_voto_multicriterio")
public class DetalleVotoMulticriterio {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "id_voto", nullable = false)
    private Long idVoto;

    @Column(name = "id_criterio", nullable = false)
    private Long idCriterio;

    @Column(name = "nota", nullable = false)
    private Double nota;

    public DetalleVotoMulticriterio() {}

    public DetalleVotoMulticriterio(Long idVoto, Long idCriterio, Double nota) {
        this.idVoto     = idVoto;
        this.idCriterio = idCriterio;
        this.nota       = nota;
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public Long getIdVoto() { return idVoto; }
    public void setIdVoto(Long idVoto) { this.idVoto = idVoto; }

    public Long getIdCriterio() { return idCriterio; }
    public void setIdCriterio(Long idCriterio) { this.idCriterio = idCriterio; }

    public Double getNota() { return nota; }
    public void setNota(Double nota) { this.nota = nota; }
}