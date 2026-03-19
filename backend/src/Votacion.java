package backend.src;
import java.util.Date;
import java.util.List;

public class Votacion {
    private int id;
    private String tipo;
    private Date inicio;
    private Date fin;
    private boolean permiteAutoVoto;
    private String estado;
    
    // Relación
    private List<Criterio> criterios;

    public List<Object> calcularRanking() {
        return null;
    }
}