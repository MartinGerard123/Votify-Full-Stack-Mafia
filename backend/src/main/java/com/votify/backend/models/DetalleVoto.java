package com.votify.backend.models;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "detalle_voto")
public class DetalleVoto {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "id_voto")
    private Long idVoto;

    @Column(name = "valor_numerico")
    private Double valorNumerico;

    @Column(name = "creado_en")
    private LocalDateTime creadoEn;



    // --- CONSTRUCTORES ---

    public DetalleVoto() {}

    public DetalleVoto(Long idVoto, Double valorNumerico) {
        this.idVoto = idVoto;
        this.valorNumerico = valorNumerico;
        this.creadoEn = LocalDateTime.now();
    }


    
    // --- GETTERS Y SETTERS ---

    public Long getId() {
        return id;
    }

    public void setId(Long id) {
        this.id = id;
    }

    public Long getIdVoto() {
        return idVoto;
    }

    public void setIdVoto(Long idVoto) {
        this.idVoto = idVoto;
    }

    public Double getValorNumerico() {
        return valorNumerico;
    }

    public void setValorNumerico(Double valorNumerico) {
        this.valorNumerico = valorNumerico;
    }

    public LocalDateTime getCreadoEn() {
        return creadoEn;
    }

    public void setCreadoEn(LocalDateTime creadoEn) {
        this.creadoEn = creadoEn;
    }
}
