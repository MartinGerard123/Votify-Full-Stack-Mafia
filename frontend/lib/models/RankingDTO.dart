class RankingDTO {
  final int idProyecto;
  final String tituloProyecto;
  final double puntuacionTotal;

  // Constructor
  RankingDTO({
    required this.idProyecto,
    required this.tituloProyecto,
    required this.puntuacionTotal,
  });

  // Fábrica para convertir el JSON que llega de Spring Boot a este objeto
  factory RankingDTO.fromJson(Map<String, dynamic> json) {
    // Buscamos la puntuación en todos los posibles nombres que Spring Boot le haya dado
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
