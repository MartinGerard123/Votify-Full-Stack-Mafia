package com.votify.backend.models.dto;

/**
 * DTO que representa un archivo adjunto enviado desde Flutter.
 * Mapea el objeto { "nombre": "...", "url": "..." } dentro del array "archivos"
 * del body JSON de /api/proyectos.
 */
public class ArchivoDTO {

    private String nombre;
    private String url;

    public ArchivoDTO() {}

    public ArchivoDTO(String nombre, String url) {
        this.nombre = nombre;
        this.url = url;
    }

    public String getNombre() { return nombre; }
    public void setNombre(String nombre) { this.nombre = nombre; }

    public String getUrl() { return url; }
    public void setUrl(String url) { this.url = url; }
}
