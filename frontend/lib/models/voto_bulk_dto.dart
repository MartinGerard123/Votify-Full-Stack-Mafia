class VotoSimple {
  final int idProyecto;
  final double puntuacion;
  final String? comentario;

  VotoSimple({
    required this.idProyecto,
    required this.puntuacion,
    this.comentario,
  });

  Map<String, dynamic> toJson() {
    return {
      'idProyecto': idProyecto,
      'puntuacion': puntuacion,
      if (comentario != null) 'comentario': comentario,
    };
  }
}

class VotoBulkDTO {
  final int idVotacion;
  final int idParticipante;
  final List<VotoSimple> votos;

  VotoBulkDTO({
    required this.idVotacion,
    required this.idParticipante,
    required this.votos,
  });

  Map<String, dynamic> toJson() {
    return {
      'idVotacion': idVotacion,
      'idParticipante': idParticipante,
      'votos': votos.map((v) => v.toJson()).toList(),
    };
  }
}