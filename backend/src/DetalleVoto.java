package backend.src;
public class DetalleVoto {
    private int id;
    private float valorNumerico;
    private String comentario;
    
    // Relación hacia el criterio que evalúa
    private Criterio criterio;
}