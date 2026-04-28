package com.votify.backend;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.ResultSet;
import java.sql.Statement;

public class TestDB {
    public static void main(String[] args) {
        try {
            Connection conn = DriverManager.getConnection(
                "jdbc:postgresql://aws-1-eu-central-1.pooler.supabase.com:5432/postgres",
                "postgres.bginffcxdcpharuyudhu",
                "dontyouworrychild"
            );
            Statement stmt = conn.createStatement();
            ResultSet rs = stmt.executeQuery("SELECT id, nombre, tipo_mecanica FROM votacion LIMIT 5;");
            while(rs.next()) {
                System.out.println("ID: " + rs.getInt("id") + " - Nombre: " + rs.getString("nombre") + " - Tipo: " + rs.getString("tipo_mecanica"));
            }
            conn.close();
        } catch (Exception e) {
            e.printStackTrace();
        }
    }
}
