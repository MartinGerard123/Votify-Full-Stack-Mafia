package com.votify.backend.models;

import jakarta.persistence.*;
import java.time.LocalDateTime;
import com.votify.backend.models.TipoMecanica;

@Entity
@Table(name = "votacion")
public class Votacion {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "id_evento")
    private Long idEvento;

    private String nombre; 

    @Column(name = "votacion_popular")
    private boolean votacionPopular;

    @Column(name = "votacion_experta")
    private boolean votacionExperta;

    private LocalDateTime inicio;
    private LocalDateTime fin;

    @Column(name = "permite_autovoto")
    private boolean permiteAutovoto;

    private String estado; 

    @Enumerated(EnumType.STRING)
    @Column(name = "tipo_mecanica", nullable = false)
    private TipoMecanica tipoMecanica = TipoMecanica.ESTANDAR; 

    @Column(name = "puntos_maximos")
    private Integer puntosMaximos;

    // Categoría a la que pertenece esta votación (UT-1)
    @Column(name = "id_categoria")
    private Long idCategoria; 

    @Column(name = "fecha_pausa")
    private LocalDateTime fechaPausa;

    @Column(name = "es_anonima")
    private boolean esAnonima = false;

    @Column(name = "comentarios_obligatorios")
    private boolean comentariosObligatorios = false;



    // --- CONSTRUCTORES ---

    public Votacion() {}



    // --- GETTERS Y SETTERS ---

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public Long getIdEvento() { return idEvento; }
    public void setIdEvento(Long idEvento) { this.idEvento = idEvento; }

    public String getNombre() { return nombre; }
    public void setNombre(String nombre) { this.nombre = nombre; }

    public boolean isVotacionPopular() { return votacionPopular; }
    public void setVotacionPopular(boolean votacionPopular) { this.votacionPopular = votacionPopular; }

    public boolean isVotacionExperta() { return votacionExperta; }
    public void setVotacionExperta(boolean votacionExperta) { this.votacionExperta = votacionExperta; }

    public LocalDateTime getInicio() { return inicio; }
    public void setInicio(LocalDateTime inicio) { this.inicio = inicio; }

    public LocalDateTime getFin() { return fin; }
    public void setFin(LocalDateTime fin) { this.fin = fin; }

    public boolean getPermiteAutovoto() { return permiteAutovoto; }
    public void setPermiteAutovoto(boolean permiteAutovoto) { this.permiteAutovoto = permiteAutovoto; }

    public String getEstado() { return calcularEstadoReal(); }
    public void setEstado(String estado) { this.estado = estado; }

    public TipoMecanica getTipoMecanica() { return tipoMecanica; }
    public void setTipoMecanica(TipoMecanica tipoMecanica) { this.tipoMecanica = tipoMecanica; }

    public Integer getPuntosMaximos() { return puntosMaximos; }
    public void setPuntosMaximos(Integer puntosMaximos) { this.puntosMaximos = puntosMaximos; }

    public Long getIdCategoria() { return idCategoria; }
    public void setIdCategoria(Long idCategoria) { this.idCategoria = idCategoria; }

    public LocalDateTime getFechaPausa() { return fechaPausa; }
    public void setFechaPausa(LocalDateTime fechaPausa) { this.fechaPausa = fechaPausa; }

    public boolean isEsAnonima() { return esAnonima; }
    public void setEsAnonima(boolean esAnonima) { this.esAnonima = esAnonima; }

    public boolean isComentariosObligatorios() { return comentariosObligatorios; }
    public void setComentariosObligatorios(boolean comentariosObligatorios) { this.comentariosObligatorios = comentariosObligatorios; }

    public String calcularEstadoReal() {
        if ("FINALIZADA".equals(estado) || "CERRADA".equals(estado)) return "FINALIZADA";
        if ("PAUSADA".equals(estado)) return "PAUSADA";
        LocalDateTime ahora = LocalDateTime.now();
        if (inicio != null && ahora.isBefore(inicio)) return "CREADA";
        if (fin != null && ahora.isAfter(fin)) return "FINALIZADA";
        if (inicio == null && fin == null) return "CREADA";
        return "ACTIVA";
    }

}