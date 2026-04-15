class VotoSimple {
  final int idProyecto;
  final double puntuacion;
  final String? comentario;

  VotoSimple({
    required this.idProyecto,
    required this.puntuacion,
    this.comentario,
  });

  Map<String, dynamic> toJson(int idVotacion, int idParticipante, int? idUsuario) {
    // 🔥 EL FIX DEFINITIVO: Si Java espera un Integer, enviarle "10.0" hace que guarde 0.
    // Al usar toInt() enviamos "10", que Java acepta perfectamente tanto si es Integer como Double.
    dynamic puntSegura = puntuacion % 1 == 0 ? puntuacion.toInt() : puntuacion;

    return {
      'idProyecto': idProyecto,
      'id_proyecto': idProyecto,
      'proyectoId': idProyecto,
      
      // Inyectamos el contexto padre por si Java espera una lista plana de Votos
      'idVotacion': idVotacion,
      'id_votacion': idVotacion,
      'idParticipante': idParticipante,
      'idUsuario': idUsuario,

      'puntuacion': puntSegura,
      'puntos': puntSegura,
      'nota': puntSegura,
      'valor': puntSegura,
      if (comentario != null) 'comentario': comentario,
    };
  }
}

class VotoBulkDTO {
  final int idVotacion;
  final int idParticipante;
  final int? idUsuario; // Lo añadimos por si el Backend lo requiere
  final List<VotoSimple> votos;

  VotoBulkDTO({
    required this.idVotacion,
    required this.idParticipante,
    this.idUsuario,
    required this.votos,
  });

  Map<String, dynamic> toJson() {
    return {
      'idVotacion': idVotacion,
      'id_votacion': idVotacion,
      'votacionId': idVotacion,
      'idParticipante': idParticipante,
      'id_participante': idParticipante,
      'participanteId': idParticipante,
      if (idUsuario != null) 'idUsuario': idUsuario,
      if (idUsuario != null) 'id_usuario': idUsuario,
      
      // Probamos los nombres de lista más comunes en Spring Boot
      'votos': votos.map((v) => v.toJson(idVotacion, idParticipante, idUsuario)).toList(),
      'votosList': votos.map((v) => v.toJson(idVotacion, idParticipante, idUsuario)).toList(),
    };
  }
}