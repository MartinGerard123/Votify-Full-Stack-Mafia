class VotacionCriterioDTO {
  final int idVotacionCriterio;
  final int idCriterio;
  final String nombre;
  final double valorMin;
  final double valorMax;
  final double peso;

  VotacionCriterioDTO({
    required this.idVotacionCriterio,
    required this.idCriterio,
    required this.nombre,
    required this.valorMin,
    required this.valorMax,
    required this.peso,
  });

  factory VotacionCriterioDTO.fromJson(Map<String, dynamic> json) {
    return VotacionCriterioDTO(
      idVotacionCriterio: json['idVotacionCriterio'] as int? ?? 0,
      idCriterio: json['idCriterio'] as int,
      nombre: json['nombre'] as String? ?? '',
      valorMin: (json['valorMin'] as num?)?.toDouble() ?? 0.0,
      valorMax: (json['valorMax'] as num?)?.toDouble() ?? 10.0,
      peso: (json['peso'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
