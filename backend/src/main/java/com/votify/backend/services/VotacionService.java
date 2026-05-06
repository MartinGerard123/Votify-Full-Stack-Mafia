package com.votify.backend.services;

import com.votify.backend.builders.VotacionBuilder;
import com.votify.backend.models.TipoMecanica;
import com.votify.backend.models.Votacion;
import com.votify.backend.repositories.VotacionRepository;
import org.springframework.stereotype.Service;

@Service
public class VotacionService {

    private final VotacionRepository votacionRepository;

    public VotacionService(VotacionRepository votacionRepository) {
        this.votacionRepository = votacionRepository;
    }

    public Votacion crearVotacion(Votacion datos) {
        VotacionBuilder builder = new VotacionBuilder()
            .conEvento(datos.getIdEvento())
            .conNombre(datos.getNombre())
            .desde(datos.getInicio())
            .hasta(datos.getFin());

        TipoMecanica mecanica = datos.getTipoMecanica() != null
            ? datos.getTipoMecanica()
            : TipoMecanica.ESTANDAR;

        switch (mecanica) {
            case REPARTO      -> builder.deReparto(datos.getPuntosMaximos());
            case RANKING      -> builder.deRanking();
            case MULTICRITERIO -> builder.multicriterio();
            default           -> builder.estandar();
        }

        if (datos.getPermiteAutovoto())         builder.permitiendoAutovoto();
        if (datos.isVotacionPopular())          builder.esPopular();
        if (datos.isVotacionExperta())          builder.esExperta();
        if (datos.getIdCategoria() != null)     builder.enCategoria(datos.getIdCategoria());

        return votacionRepository.save(builder.build());
    }
}
