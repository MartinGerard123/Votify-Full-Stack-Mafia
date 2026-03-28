package com.votify.backend.repositories;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import com.votify.backend.models.ParticipanteEvento;

@Repository
public interface ParticipanteEventoRepository extends JpaRepository<ParticipanteEvento, Long>{
    
    boolean existsByUsuarioIdAndEventoId(Long idUsuario, Long idEvento);

}
