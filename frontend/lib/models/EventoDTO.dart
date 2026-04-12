class EventoDTO {
  final int id;
  final String nombre;
  final String? descripcion;
  final String? estado;
  // 🔥 AÑADE ESTAS LÍNEAS:
  final DateTime? fechaInicioVotacion;
  final DateTime? fechaFinVotacion;

  EventoDTO({
    required this.id,
    required this.nombre,
    this.descripcion,
    this.estado,
    this.fechaInicioVotacion,
    this.fechaFinVotacion,
  });

  factory EventoDTO.fromJson(Map<String, dynamic> json) {
    // Función para parsear fechas de forma segura
    DateTime? parseFecha(dynamic fecha) {
      if (fecha == null || fecha == "") return null;
      if (fecha is String) return DateTime.tryParse(fecha);
      return null;
    }

    return EventoDTO(
      id: (json['id_evento'] ?? json['idEvento'] ?? json['id'] ?? 0) as int,
      nombre: (json['nombre'] ?? 'Sin nombre').toString(),
      descripcion: json['descripcion'],
      estado: json['estado'] ?? 'CREADO',
      fechaInicioVotacion: parseFecha(json['fechaInicioVotacion']),
      fechaFinVotacion: parseFecha(json['fechaFinVotacion']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'descripcion': descripcion,
      'estado': estado,
      'fechaInicioVotacion': fechaInicioVotacion?.toIso8601String(),
      'fechaFinVotacion': fechaFinVotacion?.toIso8601String(),
    };
  }
}