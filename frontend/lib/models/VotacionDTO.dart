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
      // Asigna un valor de respaldo si existe la clave antigua.
      nombre: json['nombre'] ?? json['tipo'] ?? 'Sin categoría', 
      
      // Asigna valores booleanos por defecto si no existen.
      votacionPopular: json['votacionPopular'] ?? false,
      votacionExperta: json['votacionExperta'] ?? false,
      tipoMecanica: json['tipoMecanica'] ?? 'ESTANDAR',
      puntosMaximos: pm != null ? (pm as num).toDouble() : null,
    );
  }
}