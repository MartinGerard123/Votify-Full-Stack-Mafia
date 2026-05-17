class ProgresoVotacionDTO {
  final String estado;
  final DateTime? fechaCierre;
  final int participacionTotal;
  final String mecanica;
  final bool esPopular;
  final bool esExperta;
  final List<ItemProgresoDTO> rankingPopular;
  final List<ItemProgresoDTO> rankingExperto;

  ProgresoVotacionDTO({
    required this.estado,
    this.fechaCierre,
    required this.participacionTotal,
    required this.mecanica,
    required this.esPopular,
    required this.esExperta,
    required this.rankingPopular,
    required this.rankingExperto,
  });

  factory ProgresoVotacionDTO.fromJson(Map<String, dynamic> json) {
    return ProgresoVotacionDTO(
      estado: json['estado'] ?? 'DESCONOCIDO',
      fechaCierre: json['fechaCierre'] != null ? DateTime.parse(json['fechaCierre']) : null,
      participacionTotal: json['participacionTotal'] ?? 0,
      mecanica: json['mecanica'] ?? 'MULTICRITERIO',
      esPopular: json['esPopular'] ?? false,
      esExperta: json['esExperta'] ?? false,
      rankingPopular: (json['rankingPopular'] as List?)
              ?.map((e) => ItemProgresoDTO.fromJson(e))
              .toList() ??
          [],
      rankingExperto: (json['rankingExperto'] as List?)
              ?.map((e) => ItemProgresoDTO.fromJson(e))
              .toList() ??
          [],
    );
  }
}

class ItemProgresoDTO {
  final int idProyecto;
  final String nombreProyecto;
  final double valor;

  ItemProgresoDTO({
    required this.idProyecto,
    required this.nombreProyecto,
    required this.valor,
  });

  factory ItemProgresoDTO.fromJson(Map<String, dynamic> json) {
    return ItemProgresoDTO(
      idProyecto: json['idProyecto'] ?? 0,
      nombreProyecto: json['nombreProyecto'] ?? 'Sin nombre',
      valor: (json['valor'] ?? 0).toDouble(),
    );
  }
}