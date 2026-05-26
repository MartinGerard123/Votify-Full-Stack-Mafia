package com.votify.backend.builders;

import com.votify.backend.models.TipoMecanica;
import com.votify.backend.models.Votacion;
import java.time.LocalDateTime;

public class VotacionBuilder implements AbstractVotacionBuilder {

    private Long idEvento;
    private String nombre;
    private TipoMecanica tipoMecanica;
    private LocalDateTime inicio;
    private LocalDateTime fin;
    private boolean permiteAutovoto = false;
    private boolean votacionPopular = false;
    private boolean votacionExperta = false;
    private boolean esAnonima = false;
    private boolean comentariosObligatorios = false;
    private Integer puntosMaximos;
    private Long idCategoria;

    public VotacionBuilder conEvento(Long idEvento) {
        this.idEvento = idEvento;
        return this;
    }

    public VotacionBuilder conNombre(String nombre) {
        this.nombre = nombre;
        return this;
    }

    public VotacionBuilder estandar() {
        this.tipoMecanica = TipoMecanica.ESTANDAR;
        return this;
    }

    public VotacionBuilder deReparto(Integer puntosMaximos) {
        this.tipoMecanica = TipoMecanica.REPARTO;
        this.puntosMaximos = puntosMaximos;
        return this;
    }

    public VotacionBuilder deRanking() {
        this.tipoMecanica = TipoMecanica.RANKING;
        return this;
    }

    public VotacionBuilder multicriterio() {
        this.tipoMecanica = TipoMecanica.MULTICRITERIO;
        return this;
    }

    public VotacionBuilder desde(LocalDateTime inicio) {
        this.inicio = inicio;
        return this;
    }

    public VotacionBuilder hasta(LocalDateTime fin) {
        this.fin = fin;
        return this;
    }

    public VotacionBuilder permitiendoAutovoto() {
        this.permiteAutovoto = true;
        return this;
    }

    public VotacionBuilder esPopular() {
        this.votacionPopular = true;
        return this;
    }

    public VotacionBuilder esExperta() {
        this.votacionExperta = true;
        return this;
    }

    public VotacionBuilder anonima() {
        this.esAnonima = true;
        return this;
    }

    public VotacionBuilder conComentariosObligatorios() {
        this.comentariosObligatorios = true;
        return this;
    }

    public VotacionBuilder enCategoria(Long idCategoria) {
        this.idCategoria = idCategoria;
        return this;
    }

    public Votacion build() {
        if (idEvento == null)
            throw new IllegalStateException("La votación debe pertenecer a un evento");
        if (nombre == null || nombre.isBlank())
            throw new IllegalStateException("La votación debe tener nombre");
        if (tipoMecanica == null)
            throw new IllegalStateException("Debe especificarse el tipo de mecánica");
        if (inicio == null || fin == null)
            throw new IllegalStateException("La votación debe tener fechas de inicio y fin");
        if (!inicio.isBefore(fin))
            throw new IllegalStateException("La fecha de inicio debe ser anterior a la de fin");
        if (tipoMecanica == TipoMecanica.REPARTO && (puntosMaximos == null || puntosMaximos <= 0))
            throw new IllegalStateException("Las votaciones REPARTO requieren puntos máximos mayores que 0");

        Votacion v = new Votacion();
        v.setIdEvento(idEvento);
        v.setNombre(nombre);
        v.setTipoMecanica(tipoMecanica);
        v.setInicio(inicio);
        v.setFin(fin);
        v.setPermiteAutovoto(permiteAutovoto);
        v.setVotacionPopular(votacionPopular);
        v.setVotacionExperta(votacionExperta);
        v.setEsAnonima(esAnonima);
        v.setComentariosObligatorios(comentariosObligatorios);
        v.setPuntosMaximos(puntosMaximos);
        v.setIdCategoria(idCategoria);
        v.setEstado("CREADO");
        return v;
    }
}
