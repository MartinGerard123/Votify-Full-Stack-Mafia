class EventoDTO {
  final int id;
  final String nombre;
  final String? descripcion;
  final String? estado;

  EventoDTO({
    required this.id,
    required this.nombre,
    this.descripcion,
    this.estado,
  });

  /// Factory para crear desde JSON (compatible con Spring Boot)
  factory EventoDTO.fromJson(Map<String, dynamic> json) {
    return EventoDTO(
      id: (json['id'] ?? json['idEvento'] ?? json['id_evento'] ?? 0) as int,
      nombre: (json['nombre'] ?? json['name'] ?? 'Sin nombre').toString(),
      descripcion: json['descripcion'] ?? json['description'],
      estado: json['estado'] ?? json['status'],
    );
  }

  /// Convertir a JSON para enviar al backend
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'descripcion': descripcion,
      'estado': estado,
    };
  }
}