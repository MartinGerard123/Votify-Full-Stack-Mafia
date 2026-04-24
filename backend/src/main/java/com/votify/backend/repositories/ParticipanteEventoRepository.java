package com.votify.backend.repositories;

import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import com.votify.backend.models.ParticipanteEvento;

@Repository
public interface ParticipanteEventoRepository extends JpaRepository<ParticipanteEvento, Long>{
    
    List<ParticipanteEvento> findByEventoId(Long idEvento);
    boolean existsByUsuarioIdAndEventoId(Long idUsuario, Long idEvento);
    Optional<ParticipanteEvento> findByUsuarioIdAndEventoId(Long idUsuario, Long idEvento);

}
