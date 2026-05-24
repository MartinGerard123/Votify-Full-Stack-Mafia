package com.votify.backend.models.dto;

import java.util.ArrayList;
import java.util.List;

/**
 * DTO de entrada para POST /api/proyectos.
 * Recibe todos los campos que Flutter envía, incluyendo la lista de archivos adjuntos
 * (ya subidos a Supabase Storage) con su nombre y URL pública.
 */
public class CrearProyectoRequestDTO {

    private String titulo;
    private String descripcion;
    private Long idEvento;

    // URL de la imagen de portada (campo imagenUrl en el JSON de Flutter)
    private String imagenUrl;

    // Lista de archivos adjuntos: [{ "nombre": "doc.pdf", "url": "https://..." }, ...]
    private List<ArchivoDTO> archivos = new ArrayList<>();

    public CrearProyectoRequestDTO() {}

    // --- GETTERS Y SETTERS ---

    public String getTitulo() { return titulo; }
    public void setTitulo(String titulo) { this.titulo = titulo; }

    public String getDescripcion() { return descripcion; }
    public void setDescripcion(String descripcion) { this.descripcion = descripcion; }

    public Long getIdEvento() { return idEvento; }
    public void setIdEvento(Long idEvento) { this.idEvento = idEvento; }

    public String getImagenUrl() { return imagenUrl; }
    public void setImagenUrl(String imagenUrl) { this.imagenUrl = imagenUrl; }

    public List<ArchivoDTO> getArchivos() { return archivos; }
    public void setArchivos(List<ArchivoDTO> archivos) { this.archivos = archivos; }
}
