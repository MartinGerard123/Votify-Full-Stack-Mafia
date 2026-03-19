package backend.src;
import java.util.List;  
public class Categoria {
    private int id;
    private String nombre;
    
    // Relación
    private List<Premio> premios;
}