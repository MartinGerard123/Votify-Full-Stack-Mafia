class CriterioDTO {
  final int id;
  final String nombre;
  final String? descripcion;
  final double valorMin;
  final double valorMax;
  final bool esPredefinido;

  CriterioDTO({
    required this.id,
    required this.nombre,
    this.descripcion,
    required this.valorMin,
    required this.valorMax,
    required this.esPredefinido,
  });

  factory CriterioDTO.fromJson(Map<String, dynamic> json) {
    return CriterioDTO(
      id: json['id'] as int,
      nombre: json['nombre'] as String? ?? '',
      descripcion: json['descripcion'] as String?,
      valorMin: (json['valorMin'] as num?)?.toDouble() ?? 0.0,
      valorMax: (json['valorMax'] as num?)?.toDouble() ?? 10.0,
      esPredefinido: json['esPredefinido'] as bool? ?? true,
    );
  }
}
