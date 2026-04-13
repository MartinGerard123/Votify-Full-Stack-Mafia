package com.votify.backend.models;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "votacion")
public class Votacion {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "id_evento")
    private Long idEvento;

    private String tipo; // Por ejemplo: "NUMERICA", "ESTRELLAS"

    private LocalDateTime inicio;
    private LocalDateTime fin;

    @Column(name = "permite_autovoto")
    private boolean permiteAutovoto;

    private String estado; // "ACTIVA", "CERRADA"



    // --- CONSTRUCTORES ---

    public Votacion() {}



    // --- GETTERS Y SETTERS ---

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public Long getIdEvento() { return idEvento; }
    public void setIdEvento(Long idEvento) { this.idEvento = idEvento; }

    public String getTipo() { return tipo; }
    public void setTipo(String tipo) { this.tipo = tipo; }

    public LocalDateTime getInicio() { return inicio; }
    public void setInicio(LocalDateTime inicio) { this.inicio = inicio; }

    public LocalDateTime getFin() { return fin; }
    public void setFin(LocalDateTime fin) { this.fin = fin; }

    public boolean getPermiteAutovoto() { return permiteAutovoto; }
    public void setPermiteAutovoto(boolean permiteAutovoto) { this.permiteAutovoto = permiteAutovoto; }

    public String getEstado() { return estado; }
    public void setEstado(String estado) { this.estado = estado; }
    
}