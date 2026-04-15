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
    // Asegura el envío de enteros si el valor carece de decimales.
    dynamic puntSegura = puntuacion % 1 == 0 ? puntuacion.toInt() : puntuacion;

    return {
      'idProyecto': idProyecto,
      'id_proyecto': idProyecto,
      'proyectoId': idProyecto,
      
      // Incluye referencias del padre para aplanar la estructura.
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
  final int? idUsuario;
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
      
      // Duplica listas con claves comunes para maximizar compatibilidad.
      'votos': votos.map((v) => v.toJson(idVotacion, idParticipante, idUsuario)).toList(),
      'votosList': votos.map((v) => v.toJson(idVotacion, idParticipante, idUsuario)).toList(),
    };
  }
}