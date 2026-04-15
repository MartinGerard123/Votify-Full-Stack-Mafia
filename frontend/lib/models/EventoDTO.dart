class EventoDTO {
  final int id;
  final String nombre;
  final String? descripcion;
  final String? _estadoOriginal; // Guardamos el estado original
  final DateTime? fechaInicioVotacion;
  final DateTime? fechaFinVotacion;

  // Getter dinámico para calcular el estado real según la fecha/hora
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
      'estado': estado, // Envía el calculado por si el backend lo guarda
      'fechaInicioVotacion': fechaInicioVotacion?.toIso8601String(),
      'fechaFinVotacion': fechaFinVotacion?.toIso8601String(),
    };
  }
}