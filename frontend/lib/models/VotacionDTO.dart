class VotacionDto {
  final int id;
  final String tipo;

  VotacionDto({
    required this.id,
    required this.tipo,
  });

  factory VotacionDto.fromJson(Map<String, dynamic> json) {
    return VotacionDto(
      id: json['id'] as int,
      // El 'tipo' indicará si es Jurado, Público, etc.
      tipo: json['tipo'] as String,
    );
  }
}