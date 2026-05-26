package com.votify.backend.services;

import com.votify.backend.builders.AbstractVotacionBuilder;
import com.votify.backend.builders.DirectorVotacion;
import com.votify.backend.builders.VotacionBuilder;
import com.votify.backend.models.Votacion;
import com.votify.backend.observers.VotacionObserver;
import com.votify.backend.observers.VotacionSubject;
import com.votify.backend.repositories.VotacionRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.time.Duration;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

@Service
public class VotacionService implements VotacionSubject {

    private static final Logger log = LoggerFactory.getLogger(VotacionService.class);

    private final VotacionRepository votacionRepository;
    private final List<VotacionObserver> observers = new ArrayList<>();

    public VotacionService(VotacionRepository votacionRepository) {
        this.votacionRepository = votacionRepository;
    }

    @Autowired(required = false)
    public void initObservers(List<VotacionObserver> observersList) {
        if (observersList != null) observersList.forEach(this::registerObserver);
    }

    @Override
    public void registerObserver(VotacionObserver o) {
        observers.add(o);
    }

    @Override
    public void removeObserver(VotacionObserver o) {
        observers.remove(o);
    }

    @Override
    public void notifyObservers(Votacion votacion, String estadoAnterior, String estadoNuevo) {
        for (VotacionObserver observer : observers) {
            try {
                observer.onCambioEstado(votacion, estadoAnterior, estadoNuevo);
            } catch (Exception e) {
                log.warn("Observer {} falló al notificar cambio de estado: {}",
                        observer.getClass().getSimpleName(), e.getMessage());
            }
        }
    }

    public Votacion crearVotacion(Votacion datos) {
        DirectorVotacion director = new DirectorVotacion(new VotacionBuilder());
        return votacionRepository.save(director.construir(datos));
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
        Votacion guardada = votacionRepository.save(votacion);
        notifyObservers(guardada, estadoReal, "PAUSADA");
        return guardada;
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

        Votacion guardada = votacionRepository.save(votacion);
        notifyObservers(guardada, estadoReal, "ACTIVA");
        return guardada;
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

        Votacion guardada = votacionRepository.save(votacion);
        notifyObservers(guardada, estadoReal, "FINALIZADA");
        return guardada;
    }
}
