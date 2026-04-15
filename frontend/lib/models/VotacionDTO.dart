class VotacionDTO {
  final int id;
  final String nombre; 
  final bool votacionPopular; 
  final bool votacionExperta; 
  final String tipoMecanica;
  final double? puntosMaximos;

  VotacionDTO({
    required this.id,
    required this.nombre,
    required this.votacionPopular,
    required this.votacionExperta,
    required this.tipoMecanica,
    this.puntosMaximos,
  });

  factory VotacionDTO.fromJson(Map<String, dynamic> json) {
    dynamic pm = json['puntosMaximos'] ?? json['puntos_maximos'];

    return VotacionDTO(
      id: json['id'] as int,
      // Leemos 'nombre' (y por si acaso quedó algún registro viejo con 'tipo', hacemos un respaldo)
      nombre: json['nombre'] ?? json['tipo'] ?? 'Sin categoría', 
      
      // Leemos los booleanos que nos manda Java (si llegan nulos por algún error, ponemos false por defecto)
      votacionPopular: json['votacionPopular'] ?? false,
      votacionExperta: json['votacionExperta'] ?? false,
      tipoMecanica: json['tipoMecanica'] ?? 'ESTANDAR',
      puntosMaximos: pm != null ? (pm as num).toDouble() : null,
    );
  }
}