package com.votify.backend.models;

import jakarta.persistence.*;

@Entity
@Table(name = "participante_evento")
public class ParticipanteEvento {
    
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_participante")
    private Long id;

    @ManyToOne
    @JoinColumn(name = "id_usuario", nullable = false)
    private Usuario usuario;

    @ManyToOne
    @JoinColumn(name = "id_evento")
    private Evento evento;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private Rol rol;



    // --- CONSTRUCTOR ---

    public ParticipanteEvento() {}



    // --- GETTERS Y SETTERS

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public Usuario getUsuario() { return usuario; }
    public void setUsuario(Usuario usuario) { this.usuario = usuario; }
    
    public Evento getEvento() { return evento; }
    public void setEvento(Evento evento) { this.evento = evento; }

    public Rol getRol() { return rol; }
    public void setRol(Rol rol) { this.rol = rol; }

}
