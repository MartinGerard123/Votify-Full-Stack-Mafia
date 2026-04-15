class EventoDTO {
  final int id;
  final String nombre;
  final String? descripcion;
  final String? _estadoOriginal;
  final DateTime? fechaInicioVotacion;
  final DateTime? fechaFinVotacion;

  // Calcula el estado actual basado en las fechas establecidas.
  String get estado {
    final ahora = DateTime.now();

    if (fechaInicioVotacion != null && fechaFinVotacion != null) {
      if (ahora.isBefore(fechaInicioVotacion!)) return 'CREADO';
      if (ahora.isAfter(fechaFinVotacion!)) return 'FINALIZADO';
      return 'ACTIVO';
    } else if (fechaInicioVotacion != null) {
      if (ahora.isBefore(fechaInicioVotacion!)) return 'CREADO';
      return 'ACTIVO';
    } else if (fechaFinVotacion != null) {
      if (ahora.isAfter(fechaFinVotacion!)) return 'FINALIZADO';
      return 'ACTIVO';
    }

    return _estadoOriginal ?? 'CREADO';
  }

  EventoDTO({
    required this.id,
    required this.nombre,
    this.descripcion,
    String? estado,
    this.fechaInicioVotacion,
    this.fechaFinVotacion,
  }) : _estadoOriginal = estado;

  factory EventoDTO.fromJson(Map<String, dynamic> json) {
    // Parsea fechas manejando posibles valores nulos.
    DateTime? parseFecha(dynamic fecha) {
      if (fecha == null || fecha == "") return null;
      if (fecha is String) return DateTime.tryParse(fecha);
      return null;
    }

    return EventoDTO(
      id: (json['id_evento'] ?? json['idEvento'] ?? json['id'] ?? 0) as int,
      nombre: (json['nombre'] ?? 'Sin nombre').toString(),
      descripcion: json['descripcion'],
      estado: json['estado'],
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