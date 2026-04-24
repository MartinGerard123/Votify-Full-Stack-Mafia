package com.votify.backend.models.dto;

import com.votify.backend.models.Evento;
import java.time.LocalDateTime;

public class EventoDTO {
    private Long id;
    private String nombre;
    private String estado;
    private String descripcion;
    private LocalDateTime fechaInicioVotacion;
    private LocalDateTime fechaFinVotacion;
    private String rolUsuario;

    public EventoDTO() {}

    // Patrón Factory Method: Construye el DTO a partir de la Entidad
    public static EventoDTO fromEntity(Evento evento, String rolUsuario) {
        EventoDTO dto = new EventoDTO();
        dto.setId(evento.getId());
        dto.setNombre(evento.getNombre());
        dto.setDescripcion(evento.getDescripcion());
        dto.setFechaInicioVotacion(evento.getFechaInicioVotacion());
        dto.setFechaFinVotacion(evento.getFechaFinVotacion());
        dto.setRolUsuario(rolUsuario);

        // --- CÁLCULO DINÁMICO DEL ESTADO ---
        String estadoReal = evento.getEstado();
        
        // Si el evento no ha sido cancelado manualmente, calculamos su estado por fechas
        if (estadoReal == null || !estadoReal.equals("CANCELADO")) {
            if (evento.getFechaInicioVotacion() != null && evento.getFechaFinVotacion() != null) {
                LocalDateTime ahora = LocalDateTime.now();
                if (ahora.isBefore(evento.getFechaInicioVotacion())) {
                    estadoReal = "CREADO";
                } else if (ahora.isAfter(evento.getFechaFinVotacion())) {
                    estadoReal = "TERMINADO";
                } else {
                    estadoReal = "ACTIVO";
                }
            } else {
                estadoReal = "CREADO";
            }
        }
        dto.setEstado(estadoReal);

        return dto;
    }

    // --- GETTERS Y SETTERS ---
    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public String getNombre() { return nombre; }
    public void setNombre(String nombre) { this.nombre = nombre; }

    public String getEstado() { return estado; }
    public void setEstado(String estado) { this.estado = estado; }

    public String getDescripcion() { return descripcion; }
    public void setDescripcion(String descripcion) { this.descripcion = descripcion; }

    public LocalDateTime getFechaInicioVotacion() { return fechaInicioVotacion; }
    public void setFechaInicioVotacion(LocalDateTime fechaInicioVotacion) { this.fechaInicioVotacion = fechaInicioVotacion; }

    public LocalDateTime getFechaFinVotacion() { return fechaFinVotacion; }
    public void setFechaFinVotacion(LocalDateTime fechaFinVotacion) { this.fechaFinVotacion = fechaFinVotacion; }

    public String getRolUsuario() { return rolUsuario; }
    public void setRolUsuario(String rolUsuario) { this.rolUsuario = rolUsuario; }
}