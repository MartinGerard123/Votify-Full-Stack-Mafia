package com.votify.backend.services;

import com.votify.backend.models.Categoria;
import com.votify.backend.models.Premio;
import com.votify.backend.models.Votacion;
import com.votify.backend.models.dto.CategoriaDTO;
import com.votify.backend.repositories.CategoriaRepository;
import com.votify.backend.repositories.VotacionRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class CategoriaService {

    private final CategoriaRepository categoriaRepository;
    private final VotacionRepository  votacionRepository;

    public CategoriaService(CategoriaRepository categoriaRepository,
                             VotacionRepository votacionRepository) {
        this.categoriaRepository = categoriaRepository;
        this.votacionRepository  = votacionRepository;
    }

    // CREAR UNA CATEGORÍA CON SUS PREMIOS
    @Transactional
    public Categoria crearCategoria(CategoriaDTO dto) {

        if (dto.getNombre() == null || dto.getNombre().isBlank()) {
            throw new IllegalArgumentException("El nombre de la categoría no puede estar vacío");
        }

        if (categoriaRepository.existsByNombre(dto.getNombre())) {
            throw new IllegalArgumentException("Ya existe una categoría con ese nombre");
        }

        // Construir la categoría
        Categoria categoria = new Categoria(
            dto.getNombre(),
            dto.getDescripcion(),
            dto.getReglas()
        );

        // Añadir los premios si se han indicado
        if (dto.getPremios() != null) {
            for (CategoriaDTO.PremioDTO pDto : dto.getPremios()) {
                if (pDto.getNombre() == null || pDto.getNombre().isBlank()) {
                    throw new IllegalArgumentException("El nombre del premio no puede estar vacío");
                }
                if (pDto.getOrden() == null || pDto.getOrden() < 1) {
                    throw new IllegalArgumentException("El orden del premio debe ser un número positivo");
                }
                Premio premio = new Premio(pDto.getNombre(), pDto.getOrden(), pDto.getCuantia(), categoria);
                categoria.getPremios().add(premio);
            }
        }

        return categoriaRepository.save(categoria);
    }

    // OBTENER TODAS LAS CATEGORÍAS
    public List<Categoria> obtenerTodas() {
        return categoriaRepository.findAll();
    }

    // OBTENER UNA CATEGORÍA POR ID
    public Categoria obtenerPorId(Long id) {
        return categoriaRepository.findById(id)
                .orElseThrow(() -> new RuntimeException("Categoría no encontrada con id: " + id));
    }

    // VINCULAR UNA VOTACIÓN A UNA CATEGORÍA
    @Transactional
    public Votacion vincularVotacionACategoria(Long idVotacion, Long idCategoria) {

        Votacion votacion = votacionRepository.findById(idVotacion)
                .orElseThrow(() -> new RuntimeException("Votación no encontrada con id: " + idVotacion));

        // Comprobar que la categoría existe antes de vincular
        if (!categoriaRepository.existsById(idCategoria)) {
            throw new RuntimeException("Categoría no encontrada con id: " + idCategoria);
        }

        votacion.setIdCategoria(idCategoria);
        return votacionRepository.save(votacion);
    }

    // ELIMINAR UNA CATEGORÍA (y sus premios en cascada)
    public void eliminarCategoria(Long id) {
        if (!categoriaRepository.existsById(id)) {
            throw new RuntimeException("Categoría no encontrada con id: " + id);
        }
        categoriaRepository.deleteById(id);
    }
}