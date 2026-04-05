package com.votify.backend.models;

import jakarta.persistence.*;

@Entity
@Table(name = "votacion") // Apunta exactamente a tu tabla en Supabase
public class Votacion {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "id_evento")
    private Long idEvento;

    @Column(name = "tipo")
    private String tipo;

    @Column(name = "permite_autovoto")
    private Boolean permiteAutovoto;

    // Constructor vacío obligatorio para Spring
    public Votacion() {}

    // --- GETTERS Y SETTERS ---
    // (Imprescindibles para que Flutter pueda leer el JSON)

    public Long getId() {
        return id;
    }

    public void setId(Long id) {
        this.id = id;
    }

    public Long getIdEvento() {
        return idEvento;
    }

    public void setIdEvento(Long idEvento) {
        this.idEvento = idEvento;
    }

    public String getTipo() {
        return tipo;
    }

    public void setTipo(String tipo) {
        this.tipo = tipo;
    }

    public Boolean getPermiteAutovoto() {
        return permiteAutovoto;
    }

    public void setPermiteAutovoto(Boolean permiteAutovoto) {
        this.permiteAutovoto = permiteAutovoto;
    }
}