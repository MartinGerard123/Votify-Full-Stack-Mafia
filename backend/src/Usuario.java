package backend.src;
import java.util.Date;
import java.util.List;

// --- CLASE ABSTRACTA BASE ---
public abstract class Usuario {
    private int id;
    private String nombre;
    private String email;
    private String contrasenaHash;

    public boolean login() {
        // Lógica de login
        return false;
    }

    public void autenticar() {
        // Lógica de autenticación
    }
}