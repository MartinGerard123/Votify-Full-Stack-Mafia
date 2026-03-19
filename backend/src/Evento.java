package backend.src;
import java.util.Date;
import java.util.List;

public class Evento {
    private int id;
    private String nombre;
    private Date fechaInicio;
    private Date fechaFin;
    private String estado;

    // Relaciones (Composición)
    private List<Categoria> categorias;
    private List<Proyecto> proyectos;
    private List<Votacion> votaciones;

    public List<Object> generarCertificados() {
        return null;
    }

    public List<Object> sugerirCriteriosIA() {
        return null;
    }
}