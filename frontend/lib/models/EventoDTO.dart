class EventoDTO {
  final int id;
  final String nombre;
  final String? estado;
  final String? descripcion;
  final DateTime? fechaInicioVotacion;
  final DateTime? fechaFinVotacion;
  final String? rolUsuario;

  EventoDTO({
    required this.id, 
    required this.nombre, 
    this.estado,
    this.descripcion,
    this.fechaInicioVotacion,
    this.fechaFinVotacion,
    this.rolUsuario,
  });

  factory EventoDTO.fromJson(Map<String, dynamic> json) {
    return EventoDTO(
      id: json['id'],
      nombre: json['nombre'],
      estado: json['estado'],
      descripcion: json['descripcion'],
      fechaInicioVotacion: json['fechaInicioVotacion'] != null ? DateTime.tryParse(json['fechaInicioVotacion'].toString()) : null,
      fechaFinVotacion: json['fechaFinVotacion'] != null ? DateTime.tryParse(json['fechaFinVotacion'].toString()) : null,
      rolUsuario: json['rolUsuario'],
    );
  }
}