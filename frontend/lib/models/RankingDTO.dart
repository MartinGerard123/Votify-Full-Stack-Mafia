class RankingDto {
  final int idProyecto;
  final String tituloProyecto;
  final double puntuacionTotal;

  // Constructor
  RankingDto({
    required this.idProyecto,
    required this.tituloProyecto,
    required this.puntuacionTotal,
  });

  // Fábrica para convertir el JSON que llega de Spring Boot a este objeto
  factory RankingDto.fromJson(Map<String, dynamic> json) {
    return RankingDto(
      idProyecto: json['idProyecto'],
      tituloProyecto: json['tituloProyecto'],
      // Esto salva la vida si el backend manda un entero:
      puntuacionTotal: (json['puntuacionTotal'] as num).toDouble(),
    );
  }
}
