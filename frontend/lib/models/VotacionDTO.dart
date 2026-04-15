class VotacionDTO {
  final int id;
  final int? idEvento;
  final String nombre;
  final bool votacionPopular;
  final bool votacionExperta;
  final String tipoMecanica; // ESTANDAR, REPARTO, RANKING
  final int? puntosMaximos; // Se usa en REPARTO

  VotacionDTO({
    required this.id,
    this.idEvento,
    required this.nombre,
    required this.votacionPopular,
    required this.votacionExperta,
    required this.tipoMecanica,
    this.puntosMaximos,
  });

  factory VotacionDTO.fromJson(Map<String, dynamic> json) {
    return VotacionDTO(
      id: json['id'] ?? 0,
      idEvento: json['idEvento'],
      nombre: json['nombre'] ?? '',
      votacionPopular: json['votacionPopular'] ?? false,
      votacionExperta: json['votacionExperta'] ?? false,
      tipoMecanica: json['tipoMecanica'] ?? json['tipo_mecanica'] ?? 'ESTANDAR',
      puntosMaximos: json['puntosMaximos'] ?? json['puntos_maximos'],
    );
  }
}