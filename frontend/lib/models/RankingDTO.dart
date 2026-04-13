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
    return RankingDTO(
      idProyecto: json['idProyecto'],
      tituloProyecto: json['tituloProyecto'],
      // Esto salva la vida si el backend manda un entero:
      puntuacionTotal: (json['puntuacionTotal'] as num).toDouble(),
    );
  }
}
