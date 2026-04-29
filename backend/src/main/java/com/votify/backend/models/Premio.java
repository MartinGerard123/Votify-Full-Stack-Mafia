package com.votify.backend.models;

import com.fasterxml.jackson.annotation.JsonIgnore;
import jakarta.persistence.*;

@Entity
@Table(name = "premio")
public class Premio {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_premio")
    private Long id;

    @Column(nullable = false)
    private String nombre; // Ej: "Primer Premio", "Mención de Honor"

    // Orden de importancia: 1 = más importante
    @Column(nullable = false)
    private Integer orden;

    // Cuantía económica o descripción del trofeo (opcional)
    private String cuantia;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_categoria", nullable = false)
    @JsonIgnore
    private Categoria categoria;



    // --- CONSTRUCTORES ---

    public Premio() {}

    public Premio(String nombre, Integer orden, String cuantia, Categoria categoria) {
        this.nombre    = nombre;
        this.orden     = orden;
        this.cuantia   = cuantia;
        this.categoria = categoria;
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

    public Categoria getCategoria() { return categoria; }
    public void setCategoria(Categoria categoria) { this.categoria = categoria; }
}