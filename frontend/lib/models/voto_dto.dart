class VotoRequestDTO {
  final int idUsuario;
  final int idVotacion;
  final int idProyecto;
  final int idParticipante;
  final double puntuacion;
  final String comentario;

  VotoRequestDTO({
    required this.idUsuario,
    required this.idVotacion,
    required this.idProyecto,
    required this.idParticipante,
    required this.puntuacion,
    required this.comentario,
  });

  Map<String, dynamic> toJson() {
    return {
      'idUsuario': idUsuario,
      'idVotacion': idVotacion,
      'idProyecto': idProyecto,
      'idParticipante': idParticipante,
      'puntuacion': puntuacion,
      'comentario': comentario,
    };
  }
}