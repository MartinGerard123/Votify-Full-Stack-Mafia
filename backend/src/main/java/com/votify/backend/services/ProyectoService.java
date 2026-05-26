package com.votify.backend.services;

import com.votify.backend.models.ArchivoProyecto;
import com.votify.backend.models.Proyecto;
import com.votify.backend.models.Rol;
import com.votify.backend.models.TipoMecanica;
import com.votify.backend.models.Usuario;
import com.votify.backend.models.Votacion;
import com.votify.backend.models.dto.ProyectoFeedbackDTO;
import com.votify.backend.models.dto.RankingDTO;
import com.votify.backend.models.dto.RankingPonderadoDTO;
import com.votify.backend.observers.ProyectoObserver;
import com.votify.backend.observers.ProyectoSubject;
import com.votify.backend.repositories.ArchivoProyectoRepository;
import com.votify.backend.repositories.EventoRepository;
import com.votify.backend.repositories.ProyectoRepository;
import com.votify.backend.repositories.UsuarioRepository;
import com.votify.backend.repositories.VotacionRepository;
import com.votify.backend.repositories.VotoRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.Optional;

@Service
public class ProyectoService implements ProyectoSubject {

    private static final Logger log = LoggerFactory.getLogger(ProyectoService.class);

    private final ProyectoRepository proyectoRepository;
    private final ArchivoProyectoRepository archivoProyectoRepository;
    private final EventoRepository eventoRepository;
    private final UsuarioRepository usuarioRepository;
    private final VotacionRepository votacionRepository;
    private final VotoRepository votoRepository;
    private final RankingPonderadoService rankingPonderadoService;
    private final List<ProyectoObserver> observers = new ArrayList<>();

    public ProyectoService(ProyectoRepository proyectoRepository,
                           ArchivoProyectoRepository archivoProyectoRepository,
                           EventoRepository eventoRepository,
                           UsuarioRepository usuarioRepository,
                           VotacionRepository votacionRepository,
                           VotoRepository votoRepository,
                           RankingPonderadoService rankingPonderadoService) {
        this.proyectoRepository = proyectoRepository;
        this.archivoProyectoRepository = archivoProyectoRepository;
        this.eventoRepository = eventoRepository;
        this.usuarioRepository = usuarioRepository;
        this.votacionRepository = votacionRepository;
        this.votoRepository = votoRepository;
        this.rankingPonderadoService = rankingPonderadoService;
    }

    @Autowired(required = false)
    public void initObservers(List<ProyectoObserver> observersList) {
        if (observersList != null) observersList.forEach(this::registerObserver);
    }

    @Override
    public void registerObserver(ProyectoObserver o) {
        observers.add(o);
    }

    @Override
    public void removeObserver(ProyectoObserver o) {
        observers.remove(o);
    }

    @Override
    public void notifyObservers(Proyecto proyecto) {
        for (ProyectoObserver observer : observers) {
            try {
                observer.onProyectoAprobado(proyecto);
            } catch (Exception e) {
                log.warn("Observer {} falló al notificar aprobación: {}",
                        observer.getClass().getSimpleName(), e.getMessage());
            }
        }
    }

    // REGISTRAR UN PROYECTO Y ASOCIARLO A UN EVENTO
    @Transactional
    public Proyecto crearProyecto(Proyecto proyecto) {
        if (proyecto.getTitulo() == null || proyecto.getTitulo().isBlank()) {
            throw new RuntimeException("El título del proyecto no puede estar vacío");
        }
        if (proyecto.getIdEvento() == null) {
            throw new RuntimeException("El proyecto debe estar asociado a un evento");
        }
        if (!eventoRepository.existsById(proyecto.getIdEvento())) {
            throw new RuntimeException("El evento no existe");
        }

        proyecto.setCreadoEn(LocalDateTime.now());
        Proyecto guardado = proyectoRepository.save(proyecto);

        // Persistir los archivos adjuntos recibidos en archivosInput (campo @Transient)
        List<Map<String, String>> archivosInput = proyecto.getArchivosInput();
        if (archivosInput != null && !archivosInput.isEmpty()) {
            for (Map<String, String> archivoMap : archivosInput) {
                String nombre = archivoMap.get("nombre");
                String url = archivoMap.get("url");
                if (nombre != null && url != null) {
                    archivoProyectoRepository.save(new ArchivoProyecto(nombre, url, guardado));
                }
            }
            guardado = proyectoRepository.findById(guardado.getId()).orElse(guardado);
        }

        return guardado;
    }

    // REGISTRAR UN PROYECTO CON SUS PARTICIPANTES DE GOLPE
    @Transactional
    public Proyecto registrarProyectoConParticipantes(Proyecto proyecto) {
        if (proyecto.getParticipantes() != null) {
            String regexEmail = "^[A-Za-z0-9+_.-]+@(.+)$";
            for (Usuario participante : proyecto.getParticipantes()) {
                if (participante.getEmail() == null || !participante.getEmail().matches(regexEmail)) {
                    throw new IllegalArgumentException("Email inválido: " + participante.getEmail());
                }
                if (participante.getPassword() == null) {
                    participante.setPassword("PasswordTemporal123!");
                }
                usuarioRepository.save(participante);
            }
        }
        proyecto.setCreadoEn(LocalDateTime.now());
        return proyectoRepository.save(proyecto);
    }

    // AÑADIR PARTICIPANTE A UN PROYECTO
    public Proyecto anyadirParticipante(Long idProyecto, Long idUsuario) {
        Proyecto proyecto = proyectoRepository.findById(idProyecto)
                .orElseThrow(() -> new RuntimeException("Proyecto no encontrado"));
        Usuario usuario = usuarioRepository.findById(idUsuario)
                .orElseThrow(() -> new RuntimeException("Usuario no encontrado"));

        if (!proyecto.getParticipantes().contains(usuario)) {
            proyecto.getParticipantes().add(usuario);
        }
        return proyectoRepository.save(proyecto);
    }

    // OBTENER PARTICIPANTES DE UN PROYECTO
    public List<Usuario> obtenerParticipantes(Long idProyecto) {
        Proyecto proyecto = proyectoRepository.findById(idProyecto)
                .orElseThrow(() -> new RuntimeException("Proyecto no encontrado"));
        return proyecto.getParticipantes();
    }

    // OBTENER TODOS LOS PROYECTOS
    public List<Proyecto> obtenerTodos() {
        return proyectoRepository.findAll();
    }

    // OBTENER UN PROYECTO POR ID
    public Proyecto obtenerPorId(Long id) {
        return proyectoRepository.findById(id)
                .orElseThrow(() -> new RuntimeException("Proyecto no encontrado"));
    }

    // OBTENER PROYECTOS DE UN EVENTO (todos, para el organizador)
    public List<Proyecto> obtenerPorEvento(Long idEvento) {
        return proyectoRepository.findByIdEvento(idEvento);
    }

    // OBTENER PROYECTOS APROBADOS DE UN EVENTO (vista pública)
    public List<Proyecto> obtenerAprobadosPorEvento(Long idEvento) {
        return proyectoRepository.findByIdEventoAndAprobadoTrue(idEvento);
    }

    // APROBAR UN PROYECTO
    @Transactional
    public Proyecto aprobarProyecto(Long id) {
        Proyecto proyecto = proyectoRepository.findById(id)
                .orElseThrow(() -> new RuntimeException("Proyecto no encontrado"));
        proyecto.setAprobado(true);
        Proyecto guardado = proyectoRepository.save(proyecto);
        notifyObservers(guardado);
        return guardado;
    }

    // EDITAR INFORMACIÓN DEL PROYECTO
    public Proyecto editarProyecto(Long id, Proyecto proyectoActualizado) {
        Optional<Proyecto> encontrado = proyectoRepository.findById(id);
        if (encontrado.isPresent()) {
            Proyecto proyecto = encontrado.get();
            proyecto.setTitulo(proyectoActualizado.getTitulo());
            proyecto.setDescripcion(proyectoActualizado.getDescripcion());
            proyecto.setUrlArchivo(proyectoActualizado.getUrlArchivo());
            return proyectoRepository.save(proyecto);
        }
        throw new RuntimeException("Proyecto no encontrado");
    }

    // ELIMINAR UN PROYECTO
    @Transactional
    public void eliminarProyecto(Long id) {
        if (!proyectoRepository.existsById(id)) {
            throw new RuntimeException("Proyecto no encontrado");
        }
        proyectoRepository.deleteById(id);
    }

    // OBTENER FEEDBACK DEL PROYECTO
    public List<ProyectoFeedbackDTO> obtenerFeedback(Long idProyecto, String filtro) {
        Proyecto proyecto = obtenerPorId(idProyecto);
        List<Votacion> votaciones = votacionRepository.findByIdEvento(proyecto.getIdEvento());
        List<ProyectoFeedbackDTO> feedbacks = new ArrayList<>();

        List<Rol> rolesFiltro = null;
        if ("POPULAR".equalsIgnoreCase(filtro)) {
            rolesFiltro = Arrays.asList(Rol.PUBLICO, Rol.PARTICIPANTE);
        } else if ("EXPERTA".equalsIgnoreCase(filtro)) {
            rolesFiltro = Arrays.asList(Rol.JURADO);
        }

        for (Votacion v : votaciones) {
            try {
                ProyectoFeedbackDTO fb = new ProyectoFeedbackDTO();
                fb.setIdVotacion(v.getId());
                fb.setMecanica(v.getTipoMecanica().name());

                int totalVotos = votoRepository.contarVotantesPorProyectoYVotacion(idProyecto, v.getId());
                fb.setTotalVotantes(totalVotos);

                if (v.getTipoMecanica() == TipoMecanica.MULTICRITERIO) {
                    List<RankingPonderadoDTO> rankingMulti = rankingPonderadoService.calcularRankingPonderado(v.getId(), filtro);
                    rankingMulti.stream()
                            .filter(r -> r.getIdProyecto().equals(idProyecto))
                            .findFirst()
                            .ifPresent(rp -> {
                                fb.setPuntuacionTotal(rp.getNotaFinalPonderada());
                                fb.setDesgloseCriterios(rp.getDesglose());
                                if (rp.getDesglose() != null && !rp.getDesglose().isEmpty()) {
                                    String best = rp.getDesglose().stream()
                                            .max(java.util.Comparator.comparing(RankingPonderadoDTO.DesgloseCriterioDTO::getNotaMedia))
                                            .map(RankingPonderadoDTO.DesgloseCriterioDTO::getNombreCriterio)
                                            .orElse(null);
                                    String worst = rp.getDesglose().stream()
                                            .min(java.util.Comparator.comparing(RankingPonderadoDTO.DesgloseCriterioDTO::getNotaMedia))
                                            .map(RankingPonderadoDTO.DesgloseCriterioDTO::getNombreCriterio)
                                            .orElse(null);
                                    fb.setMejorCriterio(best);
                                    fb.setPeorCriterio(worst);
                                }
                            });
                } else {
                    List<RankingDTO> rankingNormal;
                    if (v.getTipoMecanica() == TipoMecanica.ESTANDAR) {
                        if (rolesFiltro != null) {
                            rankingNormal = votoRepository.obtenerRankingPromedioPorRoles(v.getId(), rolesFiltro);
                        } else {
                            rankingNormal = votoRepository.obtenerRankingPromedio(v.getId());
                        }
                    } else {
                        if (rolesFiltro != null) {
                            rankingNormal = votoRepository.obtenerRankingPorRoles(v.getId(), rolesFiltro);
                        } else {
                            rankingNormal = votoRepository.obtenerRankingSimplificado(v.getId());
                        }
                    }
                    rankingNormal.stream()
                            .filter(r -> r.getIdProyecto().equals(idProyecto))
                            .findFirst()
                            .ifPresent(r -> fb.setPuntuacionTotal(r.getPuntuacionTotal()));
                }

                if (fb.getPuntuacionTotal() != null) {
                    feedbacks.add(fb);
                }
            } catch (Exception e) {
                System.err.println("Error processing feedback for votacion " + v.getId() + ": " + e.getMessage());
            }
        }
        return feedbacks;
    }
}
