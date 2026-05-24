package com.votify.backend.models;

import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.persistence.*;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "proyecto")
public class Proyecto {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false)
    private String titulo;

    @Column(length = 2000)
    private String descripcion;

    @Column(name = "id_evento")
    private Long idEvento;

    @JsonProperty("imagenUrl")
    @Column(name = "url_archivo")
    private String urlArchivo;

    @Column(name = "creado_en")
    private LocalDateTime creadoEn;

    @ManyToMany
    @JoinTable(
    name = "proyecto_usuario",
    joinColumns = @JoinColumn(name = "id_proyecto"),
    inverseJoinColumns = @JoinColumn(name = "id_usuario", referencedColumnName = "id_usuario")
    )
    private List<Usuario> participantes = new ArrayList<>();



    // --- CONSTRUCTORES ---

    public Proyecto() {}



    // --- GETTERS Y SETTERS ---

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public String getTitulo() { return titulo; }
    public void setTitulo(String titulo) { this.titulo = titulo; }

    public String getDescripcion() { return descripcion; }
    public void setDescripcion(String descripcion) { this.descripcion = descripcion; }

    public Long getIdEvento() { return idEvento; }
    public void setIdEvento(Long idEvento) { this.idEvento = idEvento; }

    public String getUrlArchivo() { return urlArchivo; }
    public void setUrlArchivo(String urlArchivo) { this.urlArchivo = urlArchivo; }

    public LocalDateTime getCreadoEn() { return creadoEn; }
    public void setCreadoEn(LocalDateTime creadoEn) { this.creadoEn = creadoEn; }

    public List<Usuario> getParticipantes() { return participantes; }
    public void setParticipantes(List<Usuario> participantes) { this.participantes = participantes; }
}