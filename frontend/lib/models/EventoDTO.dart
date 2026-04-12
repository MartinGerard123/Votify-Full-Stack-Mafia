class EventoDto {
  final int id;
  final String nombre;

  EventoDto({
    required this.id,
    required this.nombre,
  });

factory EventoDto.fromJson(Map<String, dynamic> json) {
  return EventoDto(
    // Probamos todas las combinaciones posibles que podrías tener en Java/DB
    id: (json['id_evento'] ?? json['idEvento'] ?? json['id'] ?? 0) as int, 
    nombre: (json['nombre'] ?? json['titulo'] ?? 'Sin nombre').toString(),
  );
}
}