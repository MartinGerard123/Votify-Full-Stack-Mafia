package com.votify.backend.builders;

import com.votify.backend.models.Votacion;

import java.time.LocalDateTime;

public interface AbstractVotacionBuilder {
    AbstractVotacionBuilder conEvento(Long idEvento);
    AbstractVotacionBuilder conNombre(String nombre);
    AbstractVotacionBuilder estandar();
    AbstractVotacionBuilder deReparto(Integer puntosMaximos);
    AbstractVotacionBuilder deRanking();
    AbstractVotacionBuilder multicriterio();
    AbstractVotacionBuilder desde(LocalDateTime inicio);
    AbstractVotacionBuilder hasta(LocalDateTime fin);
    AbstractVotacionBuilder permitiendoAutovoto();
    AbstractVotacionBuilder esPopular();
    AbstractVotacionBuilder esExperta();
    AbstractVotacionBuilder anonima();
    AbstractVotacionBuilder conComentariosObligatorios();
    AbstractVotacionBuilder enCategoria(Long idCategoria);
    Votacion build();
}
