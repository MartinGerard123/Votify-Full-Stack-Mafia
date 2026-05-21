package com.votify.backend.services;

import com.votify.backend.builders.VotacionBuilder;
import com.votify.backend.models.TipoMecanica;
import com.votify.backend.models.Votacion;
import com.votify.backend.repositories.VotacionRepository;
import org.springframework.stereotype.Service;
import java.time.LocalDateTime;
import java.time.Duration;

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

        if (datos.getPermiteAutovoto())             builder.permitiendoAutovoto();
        if (datos.isVotacionPopular())              builder.esPopular();
        if (datos.isVotacionExperta())              builder.esExperta();
        if (datos.isEsAnonima())                    builder.anonima();
        if (datos.isComentariosObligatorios())      builder.conComentariosObligatorios();
        if (datos.getIdCategoria() != null)         builder.enCategoria(datos.getIdCategoria());

        return votacionRepository.save(builder.build());
    }

    public Votacion editarVotacion(Long id, Votacion nuevosDatos) {
        Votacion votacionExistente = votacionRepository.findById(id)
            .orElseThrow(() -> new IllegalArgumentException("Votación no encontrada"));

        String estadoActual = votacionExistente.calcularEstadoReal();

        if ("FINALIZADA".equals(estadoActual)) {
            throw new IllegalStateException("No se puede editar una votación finalizada.");
        }

        if ("ACTIVA".equals(estadoActual) || "PAUSADA".equals(estadoActual)) {
            // En estado ACTIVA o PAUSADA solo se puede editar la fecha de fin y el estado (para pausar/reanudar/finalizar)
            votacionExistente.setFin(nuevosDatos.getFin());
            if (nuevosDatos.getEstado() != null) {
                votacionExistente.setEstado(nuevosDatos.getEstado());
            }
        } else if ("CREADA".equals(estadoActual)) {
            // En estado CREADA se permite editar todo
            votacionExistente.setNombre(nuevosDatos.getNombre());
            votacionExistente.setVotacionPopular(nuevosDatos.isVotacionPopular());
            votacionExistente.setVotacionExperta(nuevosDatos.isVotacionExperta());
            votacionExistente.setInicio(nuevosDatos.getInicio());
            votacionExistente.setFin(nuevosDatos.getFin());
            votacionExistente.setEstado(nuevosDatos.getEstado());
            votacionExistente.setTipoMecanica(nuevosDatos.getTipoMecanica());
            votacionExistente.setPuntosMaximos(nuevosDatos.getPuntosMaximos());
            votacionExistente.setEsAnonima(nuevosDatos.isEsAnonima());
            votacionExistente.setComentariosObligatorios(nuevosDatos.isComentariosObligatorios());
        }

        return votacionRepository.save(votacionExistente);
    }

    public Votacion pausarVotacion(Long id) {
        Votacion votacion = votacionRepository.findById(id)
            .orElseThrow(() -> new IllegalArgumentException("Votación no encontrada"));
            
        String estadoReal = votacion.calcularEstadoReal();
        if (!"ACTIVA".equals(estadoReal)) {
            throw new IllegalStateException("Solo se puede pausar una votación activa.");
        }
        
        votacion.setEstado("PAUSADA");
        votacion.setFechaPausa(LocalDateTime.now());
        return votacionRepository.save(votacion);
    }

    public Votacion reanudarVotacion(Long id) {
        Votacion votacion = votacionRepository.findById(id)
            .orElseThrow(() -> new IllegalArgumentException("Votación no encontrada"));
            
        String estadoReal = votacion.calcularEstadoReal();
        if (!"PAUSADA".equals(estadoReal)) {
            throw new IllegalStateException("Solo se puede reanudar una votación pausada.");
        }
        
        votacion.setEstado("ACTIVA");
        
        if (votacion.getFechaPausa() != null && votacion.getFin() != null) {
            long segundosPausada = Duration.between(votacion.getFechaPausa(), LocalDateTime.now()).getSeconds();
            votacion.setFin(votacion.getFin().plusSeconds(segundosPausada));
            votacion.setFechaPausa(null);
        }
        
        return votacionRepository.save(votacion);
    }

    public Votacion finalizarVotacion(Long id) {
        Votacion votacion = votacionRepository.findById(id)
            .orElseThrow(() -> new IllegalArgumentException("Votación no encontrada"));
            
        String estadoReal = votacion.calcularEstadoReal();
        if ("FINALIZADA".equals(estadoReal)) {
            throw new IllegalStateException("La votación ya está finalizada.");
        }
        
        votacion.setEstado("FINALIZADA");
        votacion.setFin(LocalDateTime.now());
        
        return votacionRepository.save(votacion);
    }
}
