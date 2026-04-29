package com.votify.backend.models.dto;

import java.util.List;

public class RankingPonderadoDTO {

    private Long idProyecto;
    private String tituloProyecto;

    // Nota final ponderada: Σ(NotaCriterio_n × Peso_n / 100)
    private Double notaFinalPonderada;

    // Posición en el ranking (1 = primero)
    private Integer posicion;

    // Desglose por criterio para transparencia
    private List<DesgloseCriterioDTO> desglose;



    // --- CONSTRUCTORES ---

    public RankingPonderadoDTO() {}

    public RankingPonderadoDTO(Long idProyecto, String tituloProyecto,
                                Double notaFinalPonderada, Integer posicion) {
        this.idProyecto          = idProyecto;
        this.tituloProyecto      = tituloProyecto;
        this.notaFinalPonderada  = notaFinalPonderada;
        this.posicion            = posicion;
    }



    // --- GETTERS Y SETTERS ---

    public Long getIdProyecto() { return idProyecto; }
    public void setIdProyecto(Long idProyecto) { this.idProyecto = idProyecto; }

    public String getTituloProyecto() { return tituloProyecto; }
    public void setTituloProyecto(String tituloProyecto) { this.tituloProyecto = tituloProyecto; }

    public Double getNotaFinalPonderada() { return notaFinalPonderada; }
    public void setNotaFinalPonderada(Double notaFinalPonderada) { this.notaFinalPonderada = notaFinalPonderada; }

    public Integer getPosicion() { return posicion; }
    public void setPosicion(Integer posicion) { this.posicion = posicion; }

    public List<DesgloseCriterioDTO> getDesglose() { return desglose; }
    public void setDesglose(List<DesgloseCriterioDTO> desglose) { this.desglose = desglose; }



    // --- INNER DTO: detalle por criterio ---

    public static class DesgloseCriterioDTO {
        private String nombreCriterio;
        private Double notaMedia;       // Media de todos los jurados para ese criterio
        private Double peso;            // Peso en % (ej: 40.0)
        private Double aportacion;      // notaMedia × (peso / 100)

        public DesgloseCriterioDTO() {}

        public DesgloseCriterioDTO(String nombreCriterio, Double notaMedia,
                                    Double peso, Double aportacion) {
            this.nombreCriterio = nombreCriterio;
            this.notaMedia      = notaMedia;
            this.peso           = peso;
            this.aportacion     = aportacion;
        }

        public String getNombreCriterio() { return nombreCriterio; }
        public void setNombreCriterio(String nombreCriterio) { this.nombreCriterio = nombreCriterio; }

        public Double getNotaMedia() { return notaMedia; }
        public void setNotaMedia(Double notaMedia) { this.notaMedia = notaMedia; }

        public Double getPeso() { return peso; }
        public void setPeso(Double peso) { this.peso = peso; }

        public Double getAportacion() { return aportacion; }
        public void setAportacion(Double aportacion) { this.aportacion = aportacion; }
    }
}