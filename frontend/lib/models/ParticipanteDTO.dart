class ParticipanteDTO {
  final int id;
  final int idEvento;
  final int idUsuario;
  final String nombreUsuario;
  final String emailUsuario;
  final String rol;

  ParticipanteDTO({
    required this.id,
    required this.idEvento,
    required this.idUsuario,
    required this.nombreUsuario,
    required this.emailUsuario,
    required this.rol,
  });

  factory ParticipanteDTO.fromJson(Map<String, dynamic> json) {
    return ParticipanteDTO(
      id: (json['id'] ?? 0).toInt(),
      idEvento: (json['idEvento'] ?? 0).toInt(),
      idUsuario: (json['idUsuario'] ?? 0).toInt(),
      // Mapea los campos del objeto de respuesta.
      nombreUsuario: (json['nombreUsuario'] ?? 'Sin nombre').toString(),
      emailUsuario: (json['emailUsuario'] ?? 'Sin email').toString(),
      rol: (json['rol'] ?? 'Participante').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'idEvento': idEvento,
      'idUsuario': idUsuario,
      'nombreUsuario': nombreUsuario,
      'emailUsuario': emailUsuario,
      'rol': rol,
    };
  }
}
