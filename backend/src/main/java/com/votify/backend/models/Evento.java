package com.votify.backend.models;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "evento")
public class Evento {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_evento")
    private Long idEvento;

    @Column(nullable = false)
    private String nombre;

    @Column(length = 1000)
    private String descripcion;

    @Column(nullable = false)
    private String estado = "CREADO";

    private LocalDateTime fechaInicioVotacion;
    private LocalDateTime fechaFinVotacion;

    @Column(length = 2000)
    private String reglasVotacion;


 
    // --- CONSTRUCTORES ---

    public Evento() {}



    // --- GETTERS Y SETTERS ---

    public Long getId() { return idEvento; }
    public void setId(Long idEvento) { this.idEvento = idEvento; }

    public String getNombre() { return nombre; }
    public void setNombre(String nombre) { this.nombre = nombre; }

    public String getDescripcion() { return descripcion; }
    public void setDescripcion(String descripcion) { this.descripcion = descripcion; }

    public String getEstado() { return estado; }
    public void setEstado(String estado) { this.estado = estado; }

    public LocalDateTime getFechaInicioVotacion() { return fechaInicioVotacion; }
    public void setFechaInicioVotacion(LocalDateTime fechaInicioVotacion) { this.fechaInicioVotacion = fechaInicioVotacion; }

    public LocalDateTime getFechaFinVotacion() { return fechaFinVotacion; }
    public void setFechaFinVotacion(LocalDateTime fechaFinVotacion) { this.fechaFinVotacion = fechaFinVotacion; }

    public String getReglasVotacion() { return reglasVotacion; }
    public void setReglasVotacion(String reglasVotacion) { this.reglasVotacion = reglasVotacion; }

}
