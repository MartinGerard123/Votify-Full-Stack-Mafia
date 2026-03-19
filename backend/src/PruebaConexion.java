package backend.src;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;

public class PruebaConexion {
    public static void main(String[] args) {
        // 1. Tus datos de Supabase (ajusta la contraseña)
        // 1. La URL: Añadimos 'jdbc:' al principio y '?sslmode=require' al final
        String url = "jdbc:postgresql://aws-1-eu-central-1.pooler.supabase.com:6543/postgres?sslmode=require";
        // 2. El Usuario: Fíjate que Supabase te dio uno con un punto (postgres.bginff...)
        String usuario = "postgres.bginffcxdcpharuyudhu";
        // 3. Tu contraseña: La que definiste en Supabase
        String password = "dontyouworrychild";
        //aparentemente, para java es mejor dividir los argumentos aqui, para evitar problemas con el metodo
        //de la libreria postgresql, (getConnection)

        System.out.println("Intentando conectar a Supabase...");

        // 2. Intentar la conexión
        try {
            // Cargar el driver (opcional en versiones nuevas, pero buena práctica)
            Class.forName("org.postgresql.Driver");

            Connection conexion = DriverManager.getConnection(url, usuario, password);

            if (conexion != null && !conexion.isClosed()) {
                System.out.println("✅ ¡CONEXIÓN EXITOSA!");
                System.out.println("Conectado a: " + conexion.getMetaData().getDatabaseProductName());
                
                // Cerramos la conexión para no dejarla abierta
                conexion.close();
                System.out.println("Conexión cerrada correctamente.");
            }

        } catch (ClassNotFoundException e) {
            System.err.println("❌ Error: No se encontró el driver JDBC. Revisa si agregaste el .jar a 'Referenced Libraries'.");
        } catch (SQLException e) {
            System.err.println("❌ Error de SQL: " + e.getMessage());
            System.err.println("Estado SQL: " + e.getSQLState());
        } catch (Exception e) {
            System.err.println("❌ Error inesperado: " + e.getMessage());
        }
    }
}
