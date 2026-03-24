package main.java.com.votify.backend.models.dto;

public class RankingDTO {

    private Long idProyecto;
    private String tituloProyecto;
    private Double puntuacionTotal;

    // Constructor que usaremos en la consulta a la base de datos
    public RankingDTO(Long idProyecto, String tituloProyecto, Double puntuacionTotal) {
        this.idProyecto = idProyecto;
        this.tituloProyecto = tituloProyecto;
        this.puntuacionTotal = puntuacionTotal;
    }

    // Getters y Setters (Necesarios para que Spring Boot pueda convertir esto a JSON)
    public Long getIdProyecto() { return idProyecto; }
    public void setIdProyecto(Long idProyecto) { this.idProyecto = idProyecto; }

    public String getTituloProyecto() { return tituloProyecto; }
    public void setTituloProyecto(String tituloProyecto) { this.tituloProyecto = tituloProyecto; }

    public Double getPuntuacionTotal() { return puntuacionTotal; }
    public void setPuntuacionTotal(Double puntuacionTotal) { this.puntuacionTotal = puntuacionTotal; }
}
/*El DTO es solo una "Caja vacía"
Un DTO (Data Transfer Object) no tiene ni idea de qué es Supabase, 
ni qué es PostgreSQL, ni cómo conectarse a internet. Es una clase de
 Java 100% plana. Solo sirve para almacenar datos temporalmente en la memoria
RAM de la computadora. */

//sirve para no traerme todos los atributos de la tabla proyecto, sino solo los que realmente
//necesito para mostrar el ranking...