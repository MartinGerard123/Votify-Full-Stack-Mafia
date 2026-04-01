class EventoDto {
  final int id;
  final String nombre;

  EventoDto({
    required this.id,
    required this.nombre,
  });

  // Convierte el JSON de Java a un objeto de Dart
  factory EventoDto.fromJson(Map<String, dynamic> json) {
    return EventoDto(
      // Usamos 'id_evento' porque así se llama en tu base de datos
      id: json['id_evento'] as int,
      nombre: json['nombre'] as String,
    );
  }
}