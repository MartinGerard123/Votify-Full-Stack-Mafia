class DesgloseCriterioDTO {
  final String nombre;
  final double notaMedia;
  final double peso;
  final double aportacion;

  DesgloseCriterioDTO({
    required this.nombre,
    required this.notaMedia,
    required this.peso,
    required this.aportacion,
  });

  factory DesgloseCriterioDTO.fromJson(Map<String, dynamic> json) {
    return DesgloseCriterioDTO(
      nombre: json['nombre'] as String,
      notaMedia: (json['notaMedia'] as num).toDouble(),
      peso: (json['peso'] as num).toDouble(),
      aportacion: (json['aportacion'] as num).toDouble(),
    );
  }
}

class ProyectoFeedbackDTO {
  final int idVotacion;
  final String mecanica;
  final double? puntuacionTotal;
  final List<DesgloseCriterioDTO> desgloseCriterios;

  ProyectoFeedbackDTO({
    required this.idVotacion,
    required this.mecanica,
    this.puntuacionTotal,
    required this.desgloseCriterios,
  });

  factory ProyectoFeedbackDTO.fromJson(Map<String, dynamic> json) {
    var list = json['desgloseCriterios'] as List? ?? [];
    List<DesgloseCriterioDTO> desgloseList =
        list.map((i) => DesgloseCriterioDTO.fromJson(i)).toList();

    return ProyectoFeedbackDTO(
      idVotacion: json['idVotacion'] as int,
      mecanica: json['mecanica'] as String,
      puntuacionTotal: json['puntuacionTotal'] != null
          ? (json['puntuacionTotal'] as num).toDouble()
          : null,
      desgloseCriterios: desgloseList,
    );
  }
}
