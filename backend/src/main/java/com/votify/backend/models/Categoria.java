package com.votify.backend.models;

import jakarta.persistence.*;


@Entity
@Table(name = "categoria")
public class Categoria {

    @Id 
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_categoria")
    private Long id;

    @Column(nullable = false)
    private String nombre;

    @Column(length = 2000)
    private String descripcion;

    // Reglas propias de esta categoría (ej: "Solo proyectos de IA")
    @Column(length = 2000)
    private String reglas;

    



    // --- CONSTRUCTORES ---

    public Categoria() {}

    public Categoria(String nombre, String descripcion, String reglas) {
        this.nombre      = nombre;
        this.descripcion = descripcion;
        this.reglas      = reglas;
    }



    // --- GETTERS Y SETTERS ---

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public String getNombre() { return nombre; }
    public void setNombre(String nombre) { this.nombre = nombre; }

    public String getDescripcion() { return descripcion; }
    public void setDescripcion(String descripcion) { this.descripcion = descripcion; }

    public String getReglas() { return reglas; }
    public void setReglas(String reglas) { this.reglas = reglas; }

 
}