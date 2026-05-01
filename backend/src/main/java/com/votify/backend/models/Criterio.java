package com.votify.backend.models;

import jakarta.persistence.*;

@Entity
@Table(name = "criterio")
public class Criterio {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false)
    private String nombre;

    private String descripcion;

    @Column(name = "valor_min", nullable = false)
    private Double valorMin = 0.0;

    @Column(name = "valor_max", nullable = false)
    private Double valorMax = 10.0;

    @Column(name = "es_predefinido")
    private boolean esPredefinido = true;



    // --- CONSTRUCTORES ---

    public Criterio() {}

    public Criterio(String nombre, String descripcion, Double valorMin, Double valorMax, boolean esPredefinido) {
        this.nombre = nombre;
        this.descripcion = descripcion;
        this.valorMin = valorMin;
        this.valorMax = valorMax;
        this.esPredefinido = esPredefinido;
    }



    // --- GETTERS Y SETTERS ---

    @Column(name = "nombre")
    private String nombre;

    @Column(name = "valor_min")
    private Double valorMin;

    @Column(name = "valor_max")
    private Double valorMax;

    @Column(name = "peso")
    private Double peso;

    @Column(name = "descripcion")
    private String descripcion;

    @Column(name = "es_predefinido")
    private Boolean esPredefinido;

    @Column(name = "id_votacion")
    private Long idVotacion;

    @Column(name = "tipo_evaluacion")
    private String tipoEvaluacion;

    public Criterio() {}

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public String getNombre() { return nombre; }
    public void setNombre(String nombre) { this.nombre = nombre; }

    public String getDescripcion() { return descripcion; }
    public void setDescripcion(String descripcion) { this.descripcion = descripcion; }

    public Double getValorMin() { return valorMin; }
    public void setValorMin(Double valorMin) { this.valorMin = valorMin; }

    public Double getValorMax() { return valorMax; }
    public void setValorMax(Double valorMax) { this.valorMax = valorMax; }

    public Double getPeso() { return peso; }
    public void setPeso(Double peso) { this.peso = peso; }

    public String getDescripcion() { return descripcion; }
    public void setDescripcion(String descripcion) { this.descripcion = descripcion; }

    public Boolean getEsPredefinido() { return esPredefinido; }
    public void setEsPredefinido(Boolean esPredefinido) { this.esPredefinido = esPredefinido; }

    public Long getIdVotacion() { return idVotacion; }
    public void setIdVotacion(Long idVotacion) { this.idVotacion = idVotacion; }

    public String getTipoEvaluacion() { return tipoEvaluacion; }
    public void setTipoEvaluacion(String tipoEvaluacion) { this.tipoEvaluacion = tipoEvaluacion; }
}
