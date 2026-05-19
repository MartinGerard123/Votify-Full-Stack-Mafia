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
      nombre: json['nombreCriterio'] as String? ?? json['nombre'] as String? ?? 'Criterio',
      notaMedia: (json['notaMedia'] as num?)?.toDouble() ?? 0.0,
      peso: (json['peso'] as num?)?.toDouble() ?? 0.0,
      aportacion: (json['aportacion'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class ProyectoFeedbackDTO {
  final int idVotacion;
  final String mecanica;
  final double? puntuacionTotal;
  final List<DesgloseCriterioDTO> desgloseCriterios;
  final int? totalVotantes;
  final String? mejorCriterio;
  final String? peorCriterio;

  ProyectoFeedbackDTO({
    required this.idVotacion,
    required this.mecanica,
    this.puntuacionTotal,
    required this.desgloseCriterios,
    this.totalVotantes,
    this.mejorCriterio,
    this.peorCriterio,
  });

  factory ProyectoFeedbackDTO.fromJson(Map<String, dynamic> json) {
    var list = json['desgloseCriterios'] ?? json['desglose_criterios'] as List? ?? [];
    List<DesgloseCriterioDTO> desgloseList =
        (list as List).map((i) => DesgloseCriterioDTO.fromJson(i as Map<String, dynamic>)).toList();

    int parsedIdVotacion = 0;
    dynamic idVot = json['idVotacion'] ?? json['id_votacion'];
    if (idVot is int) {
      parsedIdVotacion = idVot;
    } else if (idVot != null) {
      parsedIdVotacion = int.tryParse(idVot.toString()) ?? 0;
    }

    dynamic punt = json['puntuacionTotal'] ?? json['puntuacion_total'] ?? json['total'] ?? json['puntuacion'];
    double? parsedPunt;
    if (punt is num) {
      parsedPunt = punt.toDouble();
    } else if (punt is String) {
      parsedPunt = double.tryParse(punt);
    }

    return ProyectoFeedbackDTO(
      idVotacion: parsedIdVotacion,
      mecanica: json['mecanica']?.toString() ?? json['tipo_mecanica']?.toString() ?? 'ESTANDAR',
      puntuacionTotal: parsedPunt,
      desgloseCriterios: desgloseList,
      totalVotantes: json['totalVotantes'] ?? json['total_votantes'] ?? 0,
      mejorCriterio: json['mejorCriterio'] ?? json['mejor_criterio'],
      peorCriterio: json['peorCriterio'] ?? json['peor_criterio'],
    );
  }
}
