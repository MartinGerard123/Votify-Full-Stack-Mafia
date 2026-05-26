package com.votify.backend.builders;

import com.votify.backend.models.TipoMecanica;
import com.votify.backend.models.Votacion;

/**
 * Director del patrón Builder.
 * Conoce las recetas de construcción de cada tipo de Votacion y orquesta
 * los pasos del VotacionBuilder — el cliente solo le pasa los datos crudos.
 */
public class DirectorVotacion {

    private final AbstractVotacionBuilder builder;

    public DirectorVotacion(AbstractVotacionBuilder builder) {
        this.builder = builder;
    }

    public Votacion construir(Votacion datos) {
        // Paso 1 — campos obligatorios
        builder.conEvento(datos.getIdEvento())
               .conNombre(datos.getNombre())
               .desde(datos.getInicio())
               .hasta(datos.getFin());

        // Paso 2 — mecánica de votación
        TipoMecanica mecanica = datos.getTipoMecanica() != null
                ? datos.getTipoMecanica()
                : TipoMecanica.ESTANDAR;

        switch (mecanica) {
            case REPARTO      -> builder.deReparto(datos.getPuntosMaximos());
            case RANKING      -> builder.deRanking();
            case MULTICRITERIO -> builder.multicriterio();
            default           -> builder.estandar();
        }

        // Paso 3 — opciones de comportamiento
        if (datos.getPermiteAutovoto())        builder.permitiendoAutovoto();
        if (datos.isVotacionPopular())         builder.esPopular();
        if (datos.isVotacionExperta())         builder.esExperta();
        if (datos.isEsAnonima())               builder.anonima();
        if (datos.isComentariosObligatorios()) builder.conComentariosObligatorios();
        if (datos.getIdCategoria() != null)    builder.enCategoria(datos.getIdCategoria());

        return builder.build();
    }
}
