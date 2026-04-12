package com.votify.backend.models;

import jakarta.persistence.*;
import com.fasterxml.jackson.annotation.JsonIgnore; // 🔥 Súper importante

@Entity
@Table(name = "participante_evento")
public class ParticipanteEvento {
    
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_participante")
    private Long id;

    // 🔥 1. LAZY: No vayas a la base de datos a por el usuario a menos que te lo pida
    // 🔥 2. JsonIgnore: No metas todo el objeto Usuario en el JSON
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_usuario", nullable = false)
    @JsonIgnore
    private Usuario usuario;

    // 🔥 1. LAZY: No vayas a la base de datos a por el evento automáticamente
    // 🔥 2. JsonIgnore: Evita bucles infinitos en el JSON
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_evento")
    @JsonIgnore
    private Evento evento;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private Rol rol;

    // --- CONSTRUCTOR ---
    public ParticipanteEvento() {}

    // --- GETTERS Y SETTERS ---
    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public Usuario getUsuario() { return usuario; }
    public void setUsuario(Usuario usuario) { this.usuario = usuario; }
    
    public Evento getEvento() { return evento; }
    public void setEvento(Evento evento) { this.evento = evento; }

    public Rol getRol() { return rol; }
    public void setRol(Rol rol) { this.rol = rol; }
}