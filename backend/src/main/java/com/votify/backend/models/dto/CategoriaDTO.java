package com.votify.backend.models.dto;

import java.util.List;

public class CategoriaDTO {

    private String nombre;
    private String descripcion;
    private String reglas;
    private List<PremioDTO> premios;



    // --- CONSTRUCTORES ---

    public CategoriaDTO() {}



    // --- GETTERS Y SETTERS ---

    public String getNombre() { return nombre; }
    public void setNombre(String nombre) { this.nombre = nombre; }

    public String getDescripcion() { return descripcion; }
    public void setDescripcion(String descripcion) { this.descripcion = descripcion; }

    public String getReglas() { return reglas; }
    public void setReglas(String reglas) { this.reglas = reglas; }

    public List<PremioDTO> getPremios() { return premios; }
    public void setPremios(List<PremioDTO> premios) { this.premios = premios; }



    // --- INNER DTO ---

    public static class PremioDTO {
        private String nombre;
        private Integer orden;
        private String cuantia;

        public String getNombre() { return nombre; }
        public void setNombre(String nombre) { this.nombre = nombre; }

        public Integer getOrden() { return orden; }
        public void setOrden(Integer orden) { this.orden = orden; }

        public String getCuantia() { return cuantia; }
        public void setCuantia(String cuantia) { this.cuantia = cuantia; }
    }
}