package com.votify.backend.models;

import jakarta.persistence.*;

@Entity
@Table(name = "premio")
public class Premio {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_premio")
    private Long id;

    @Column(nullable = false)
    private String nombre;

    @Column(nullable = false)
    private Integer orden;

    private String cuantia;

    // Premio vinculado directamente a una votación
    @Column(name = "id_votacion", nullable = false)
    private Long idVotacion;



    // --- CONSTRUCTORES ---

    public Premio() {}

    public Premio(String nombre, Integer orden, String cuantia, Long idVotacion) {
        this.nombre     = nombre;
        this.orden      = orden;
        this.cuantia    = cuantia;
        this.idVotacion = idVotacion;
    }



    // --- GETTERS Y SETTERS ---

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public String getNombre() { return nombre; }
    public void setNombre(String nombre) { this.nombre = nombre; }

    public Integer getOrden() { return orden; }
    public void setOrden(Integer orden) { this.orden = orden; }

    public String getCuantia() { return cuantia; }
    public void setCuantia(String cuantia) { this.cuantia = cuantia; }

    public Long getIdVotacion() { return idVotacion; }
    public void setIdVotacion(Long idVotacion) { this.idVotacion = idVotacion; }
}