class VotacionDTO {
  final int id;
  final String tipo;

  VotacionDTO({
    required this.id,
    required this.tipo,
  });

  factory VotacionDTO.fromJson(Map<String, dynamic> json) {
    return VotacionDTO(
      id: json['id'] as int,
      // El 'tipo' indicará si es Jurado, Público, etc.
      tipo: json['tipo'] as String,
    );
  }
}