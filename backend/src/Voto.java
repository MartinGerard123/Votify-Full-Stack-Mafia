package backend.src;
import java.util.Date;
import java.util.List;  
public class Voto {
    private int id;
    private Date fechaHora;
    private String hashValidacion;
    private boolean esAuditable;
    
    // Relación
    private List<DetalleVoto> detalles;

    public boolean validar() {
        // Lógica para verificar el hash de inalterabilidad
        return true;
    }
}