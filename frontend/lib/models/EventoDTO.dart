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
      // 🔥 CORREGIDO: Ahora busca 'id' en lugar de 'id_evento'
      id: json['id'] as int, 
      nombre: json['nombre'] as String,
    );
  }
}