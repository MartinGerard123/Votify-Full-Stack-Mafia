class RankingDTO {
  final int idProyecto;
  final String tituloProyecto;
  final double puntuacionTotal;

  RankingDTO({
    required this.idProyecto,
    required this.tituloProyecto,
    required this.puntuacionTotal,
  });

  factory RankingDTO.fromJson(Map<String, dynamic> json) {
    // Normaliza el campo de puntuación en base a las distintas respuestas del servidor.
    dynamic punt = json['puntuacionTotal'] ?? json['puntuacion_total'] ?? json['puntuacion'] ?? json['totalPuntos'] ?? json['total'] ?? 0;
    
    double parsedPunt = 0.0;
    if (punt is num) {
      parsedPunt = punt.toDouble();
    } else if (punt is String) {
      parsedPunt = double.tryParse(punt) ?? 0.0;
    }

    return RankingDTO(
      idProyecto: json['idProyecto'] ?? json['id_proyecto'] ?? json['proyectoId'] ?? json['id'] ?? 0,
      tituloProyecto: json['tituloProyecto'] ?? json['titulo_proyecto'] ?? json['nombre'] ?? 'Desconocido',
      puntuacionTotal: parsedPunt,
    );
  }
}
