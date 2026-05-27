package com.votify.backend.models;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "voto_criterio_detalle")
public class VotoCriterioDetalle {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "id_voto", nullable = false)
    private Long idVoto;

    @Column(name = "id_criterio", nullable = false)
    private Long idCriterio;

    @Column(nullable = false)
    private Double nota;

    @Column(name = "creado_en")
    private LocalDateTime creadoEn;



    // --- CONSTRUCTORES ---

    public VotoCriterioDetalle() {}

    public VotoCriterioDetalle(Long idVoto, Long idCriterio, Double nota) {
        this.idVoto = idVoto;
        this.idCriterio = idCriterio;
        this.nota = nota;
        this.creadoEn = LocalDateTime.now();
    }



    // --- GETTERS Y SETTERS ---

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public Long getIdVoto() { return idVoto; }
    public void setIdVoto(Long idVoto) { this.idVoto = idVoto; }

    public Long getIdCriterio() { return idCriterio; }
    public void setIdCriterio(Long idCriterio) { this.idCriterio = idCriterio; }

    public Double getNota() { return nota; }
    public void setNota(Double nota) { this.nota = nota; }

    public LocalDateTime getCreadoEn() { return creadoEn; }
    public void setCreadoEn(LocalDateTime creadoEn) { this.creadoEn = creadoEn; }
}
