package com.votify.backend.models;

import com.fasterxml.jackson.annotation.JsonManagedReference;
import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.persistence.*;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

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

    @Column(nullable = false)
    private boolean aprobado = false;

    @ManyToMany
    @JoinTable(
        name = "proyecto_usuario",
        joinColumns = @JoinColumn(name = "id_proyecto"),
        inverseJoinColumns = @JoinColumn(name = "id_usuario", referencedColumnName = "id_usuario")
    )
    private List<Usuario> participantes = new ArrayList<>();

    // Relación persistida con los archivos adjuntos ya guardados en BD
    @JsonManagedReference
    @OneToMany(mappedBy = "proyecto", cascade = CascadeType.ALL, orphanRemoval = true)
    private List<ArchivoProyecto> archivos = new ArrayList<>();

    // Campo temporal: recibe la lista [ {nombre, url}, ... ] del JSON de Flutter.
    // @Transient = JPA no lo mapea a ninguna columna; solo vive durante la deserialización.
    @Transient
    private List<Map<String, String>> archivosInput = new ArrayList<>();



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

    public List<ArchivoProyecto> getArchivos() { return archivos; }
    public void setArchivos(List<ArchivoProyecto> archivos) { this.archivos = archivos; }

    public List<Map<String, String>> getArchivosInput() { return archivosInput; }
    public void setArchivosInput(List<Map<String, String>> archivosInput) { this.archivosInput = archivosInput; }

    public boolean isAprobado() { return aprobado; }
    public void setAprobado(boolean aprobado) { this.aprobado = aprobado; }
}
