import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/evento_service.dart';
import '../services/votacion_service.dart';
import '../services/criterio_service.dart';
import '../models/criterio_dto.dart';
import '../models/criterio_fila_data.dart';

class CategoriaItem {
  TextEditingController controller;
  bool popularHabilitada;
  bool expertaHabilitada;
  DateTime? fechaInicioVotacion;
  DateTime? fechaFinVotacion;
  String tipoMecanica;
  TextEditingController puntosController;
  List<CriterioFilaData> criteriosMulti;

  CategoriaItem({
    required this.controller,
    this.popularHabilitada = true,
    this.expertaHabilitada = false,
    this.fechaInicioVotacion,
    this.fechaFinVotacion,
    this.tipoMecanica = 'ESTANDAR',
    TextEditingController? puntosController,
    List<CriterioFilaData>? criteriosMulti,
  })  : puntosController = puntosController ?? TextEditingController(),
        criteriosMulti = criteriosMulti ?? [];
}

class ModalCrearEvento extends StatefulWidget {
  const ModalCrearEvento({super.key});

  @override
  State<ModalCrearEvento> createState() => _ModalCrearEventoState();
}

class _ModalCrearEventoState extends State<ModalCrearEvento> {
  final _eventoService = EventoService();
  final _votacionService = VotacionService();
  final _criterioService = CriterioService();

  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _descripcionController = TextEditingController();

  DateTime? _fechaInicio;
  DateTime? _fechaFin;

  final List<CategoriaItem> _categorias = [];
  List<CriterioDTO> _criteriosPredefinidos = [];
  bool _cargandoCriterios = false;
  bool _guardando = false;

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    for (var cat in _categorias) {
      cat.controller.dispose();
      cat.puntosController.dispose();
      for (var f in cat.criteriosMulti) {
        f.dispose();
      }
    }
    super.dispose();
  }

  Future<void> _cargarCriteriosPredefinidos() async {
    if (_criteriosPredefinidos.isNotEmpty || _cargandoCriterios) return;
    setState(() => _cargandoCriterios = true);
    try {
      final criterios = await _criterioService.obtenerCriteriosPredefinidos();
      if (mounted) setState(() {
        _criteriosPredefinidos = criterios;
        _cargandoCriterios = false;
      });
    } catch (_) {
      if (mounted) setState(() => _cargandoCriterios = false);
    }
  }

  Future<void> _seleccionarFecha(BuildContext context, bool esInicio) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: (esInicio ? _fechaInicio : _fechaFin) ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2050),
    );

    if (pickedDate != null && mounted) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime((esInicio ? _fechaInicio : _fechaFin) ?? DateTime.now()),
        builder: (BuildContext context, Widget? child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          );
        },
      );

      if (pickedTime != null) {
        final dateTimeCompleto = DateTime(
          pickedDate.year, pickedDate.month, pickedDate.day,
          pickedTime.hour, pickedTime.minute,
        );

        DateTime? nuevaInicio = esInicio ? dateTimeCompleto : _fechaInicio;
        DateTime? nuevaFin = esInicio ? _fechaFin : dateTimeCompleto;

        if (nuevaInicio != null && nuevaFin != null && nuevaInicio.isAfter(nuevaFin)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('La fecha de inicio no puede ser posterior a la fecha de fin'),
              backgroundColor: Colors.red));
          return;
        }

        setState(() {
          if (esInicio) _fechaInicio = dateTimeCompleto; else _fechaFin = dateTimeCompleto;
        });
      }
    }
  }

  Future<void> _seleccionarFechaVotacion(BuildContext context, bool esInicio, CategoriaItem cat) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: (esInicio ? cat.fechaInicioVotacion : cat.fechaFinVotacion) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );

    if (pickedDate != null && mounted) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime((esInicio ? cat.fechaInicioVotacion ?? _fechaInicio : cat.fechaFinVotacion ?? _fechaFin) ?? DateTime.now()),
        builder: (BuildContext context, Widget? child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          );
        },
      );

      if (pickedTime != null) {
        final dateTimeCompleto = DateTime(
          pickedDate.year, pickedDate.month, pickedDate.day,
          pickedTime.hour, pickedTime.minute,
        );

        DateTime? nuevaInicio = esInicio ? dateTimeCompleto : cat.fechaInicioVotacion;
        DateTime? nuevaFin = esInicio ? cat.fechaFinVotacion : dateTimeCompleto;

        if (nuevaInicio != null && nuevaFin != null && nuevaInicio.isAfter(nuevaFin)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('La fecha de inicio no puede ser posterior a la fecha de fin'),
              backgroundColor: Colors.red));
          return;
        }

        if (nuevaInicio != null && _fechaInicio != null && nuevaInicio.isBefore(_fechaInicio!)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('La fecha de inicio de la votación no puede ser anterior a la del evento'),
              backgroundColor: Colors.red));
          return;
        }

        if (nuevaFin != null && _fechaFin != null && nuevaFin.isAfter(_fechaFin!)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('La fecha de fin de la votación no puede ser posterior a la del evento'),
              backgroundColor: Colors.red));
          return;
        }

        setState(() {
          if (esInicio) cat.fechaInicioVotacion = dateTimeCompleto;
          else cat.fechaFinVotacion = dateTimeCompleto;
        });
      }
    }
  }

  void _addCategoriaField() {
    setState(() {
      _categorias.insert(0, CategoriaItem(
        controller: TextEditingController(),
        fechaInicioVotacion: _fechaInicio,
        fechaFinVotacion: _fechaFin,
      ));
    });
  }

  void _addCategoriaDesdePlantilla(String tipo) {
    List<CategoriaItem> plantilla = [];
    switch (tipo) {
      case 'ESTANDAR':
        plantilla = [
          CategoriaItem(controller: TextEditingController(text: 'Innovación'), tipoMecanica: 'ESTANDAR', popularHabilitada: true, expertaHabilitada: true, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin),
          CategoriaItem(controller: TextEditingController(text: 'Técnica'), tipoMecanica: 'ESTANDAR', popularHabilitada: false, expertaHabilitada: true, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin),
          CategoriaItem(controller: TextEditingController(text: 'Presentación'), tipoMecanica: 'ESTANDAR', popularHabilitada: true, expertaHabilitada: false, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin),
        ];
        break;
      case 'DISEÑO':
        plantilla = [
          CategoriaItem(controller: TextEditingController(text: 'Estética'), tipoMecanica: 'ESTANDAR', popularHabilitada: true, expertaHabilitada: true, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin),
          CategoriaItem(controller: TextEditingController(text: 'Experiencia de usuario (UX)'), tipoMecanica: 'ESTANDAR', popularHabilitada: false, expertaHabilitada: true, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin),
        ];
        break;
      case 'ACADEMICA':
        plantilla = [
          CategoriaItem(controller: TextEditingController(text: 'Eficiencia'), tipoMecanica: 'ESTANDAR', popularHabilitada: false, expertaHabilitada: true, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin),
          CategoriaItem(controller: TextEditingController(text: 'Diseño de código'), tipoMecanica: 'ESTANDAR', popularHabilitada: false, expertaHabilitada: true, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin),
          CategoriaItem(controller: TextEditingController(text: 'Impacto social'), tipoMecanica: 'ESTANDAR', popularHabilitada: true, expertaHabilitada: false, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin),
        ];
        break;
    }
    setState(() {
      _categorias.insertAll(0, plantilla);
    });
  }

  void _removeCategoriaField(int index) {
    setState(() {
      for (var f in _categorias[index].criteriosMulti) {
        f.dispose();
      }
      _categorias[index].controller.dispose();
      _categorias.removeAt(index);
    });
  }

  double _totalPeso(CategoriaItem cat) {
    return cat.criteriosMulti.fold(
        0.0, (sum, f) => sum + (double.tryParse(f.pesoController.text) ?? 0.0));
  }

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildDateChip({
    required DateTime? date,
    required String placeholder,
    required VoidCallback onTap,
  }) {
    final bool hasDate = date != null;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: hasDate ? const Color(0xFFEEF2FF) : const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasDate ? const Color(0xFF6366F1) : const Color(0xFFE5E7EB),
            width: hasDate ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.calendar_today_rounded,
              size: 13,
              color: hasDate ? const Color(0xFF6366F1) : const Color(0xFF9CA3AF),
            ),
            const SizedBox(width: 7),
            Text(
              hasDate ? _formatDate(date!) : placeholder,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: hasDate ? const Color(0xFF6366F1) : const Color(0xFF6B7280),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVoteToggle({
    required bool value,
    required String label,
    required IconData icon,
    required Color color,
    required Color bgColor,
    required Function(bool) onChanged,
  }) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: value ? bgColor : const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: value ? color : const Color(0xFFE5E7EB),
            width: value ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: value ? color : const Color(0xFF9CA3AF)),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: value ? color : const Color(0xFF6B7280),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: const Color(0xFF374151),
      ),
    );
  }

  InputDecoration _inputDeco(String hint, {IconData? icon, int? maxLines}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF9CA3AF)),
      prefixIcon: icon != null ? Icon(icon, size: 18, color: const Color(0xFF9CA3AF)) : null,
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB), width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      isDense: true,
    );
  }

  InputDecoration _inputDecoSmall(String hint, {IconData? icon, String? suffix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF9CA3AF)),
      prefixIcon: icon != null ? Icon(icon, size: 16, color: const Color(0xFF9CA3AF)) : null,
      suffixText: suffix,
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      isDense: true,
    );
  }

  Widget _buildPanelMulticriterio(int catIndex) {
    final cat = _categorias[catIndex];
    final totalPeso = _totalPeso(cat);
    final pesoValido = (totalPeso - 100.0).abs() < 0.01;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Criterios',
              style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF374151)),
            ),
            GestureDetector(
              onTap: _cargandoCriterios
                  ? null
                  : () => setState(() => cat.criteriosMulti.add(CriterioFilaData())),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add_rounded, size: 13, color: Color(0xFF6366F1)),
                    const SizedBox(width: 4),
                    Text('Criterio', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF6366F1))),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        ...List.generate(cat.criteriosMulti.length, (i) {
          final fila = cat.criteriosMulti[i];

          final List<DropdownMenuItem<String>> items = [
            ..._criteriosPredefinidos.map((c) => DropdownMenuItem<String>(
                  value: c.id.toString(),
                  child: Text(c.nombre, style: const TextStyle(fontSize: 12)),
                )),
            const DropdownMenuItem<String>(
              value: '__nuevo__',
              child: Text('+ Crear nuevo criterio',
                  style: TextStyle(fontSize: 12, color: Color(0xFF6366F1))),
            ),
          ];

          final String? dropdownValue = fila.esPersonalizado
              ? '__nuevo__'
              : (fila.idCriterio != null ? fila.idCriterio.toString() : null);

          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<String>(
                        value: dropdownValue,
                        hint: Text('Criterio', style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF9CA3AF))),
                        style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF111827)),
                        decoration: InputDecoration(
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5)),
                          filled: true, fillColor: Colors.white, isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                        ),
                        items: items,
                        onChanged: (val) {
                          setState(() {
                            if (val == '__nuevo__') {
                              fila.esPersonalizado = true;
                              fila.idCriterio = null;
                            } else {
                              fila.esPersonalizado = false;
                              fila.idCriterio = int.tryParse(val ?? '');
                            }
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 70,
                      child: TextField(
                        controller: fila.pesoController,
                        keyboardType: TextInputType.number,
                        style: GoogleFonts.inter(fontSize: 12),
                        decoration: _inputDecoSmall('0', suffix: '%').copyWith(
                          labelText: 'Peso %',
                          labelStyle: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF6B7280)),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 4),
                    InkWell(
                      onTap: () => setState(() {
                        fila.dispose();
                        cat.criteriosMulti.removeAt(i);
                      }),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444).withOpacity(0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.remove_rounded, color: Color(0xFFEF4444), size: 15),
                      ),
                    ),
                  ],
                ),
                if (fila.esPersonalizado) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: fila.nombreController,
                          style: GoogleFonts.inter(fontSize: 12),
                          decoration: _inputDecoSmall('Nombre del criterio').copyWith(
                            labelText: 'Nombre del criterio',
                            labelStyle: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF6B7280)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 60,
                        child: TextField(
                          controller: fila.valorMinController,
                          keyboardType: TextInputType.number,
                          style: GoogleFonts.inter(fontSize: 12),
                          decoration: _inputDecoSmall('0').copyWith(
                            labelText: 'Mín',
                            labelStyle: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF6B7280)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 60,
                        child: TextField(
                          controller: fila.valorMaxController,
                          keyboardType: TextInputType.number,
                          style: GoogleFonts.inter(fontSize: 12),
                          decoration: _inputDecoSmall('10').copyWith(
                            labelText: 'Máx',
                            labelStyle: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF6B7280)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        }),

        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: pesoValido ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: pesoValido ? const Color(0xFF059669) : const Color(0xFFEF4444),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                pesoValido ? Icons.check_circle_rounded : Icons.error_rounded,
                size: 14,
                color: pesoValido ? const Color(0xFF059669) : const Color(0xFFEF4444),
              ),
              const SizedBox(width: 6),
              Text(
                'Total pesos: ${totalPeso.toStringAsFixed(0)}% / 100%'
                '${pesoValido ? '' : '  — debe ser exactamente 100%'}',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: pesoValido ? const Color(0xFF059669) : const Color(0xFFEF4444),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 500,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE0E4FF), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withOpacity(0.15),
            blurRadius: 60,
            offset: const Offset(0, 20),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Gradient header
          Container(
            padding: const EdgeInsets.fromLTRB(24, 22, 20, 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [const Color(0xFFEEF2FF), const Color(0xFFF0EDFF), const Color(0xFFFDF4FF)],
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(bottom: BorderSide(color: const Color(0xFFE0E4FF), width: 1)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6366F1).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.event_rounded, color: Color(0xFF6366F1), size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Crear Nuevo Evento',
                        style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w700, color: const Color(0xFF111827)),
                      ),
                      Text(
                        'Configura el evento y sus categorías de votación',
                        style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF6B7280)),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.close_rounded, size: 18, color: Color(0xFF6B7280)),
                  ),
                ),
              ],
            ),
          ),

          // Scrollable body
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nombre
                  _sectionLabel('Nombre del evento'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nombreController,
                    style: GoogleFonts.inter(fontSize: 14),
                    decoration: _inputDeco('ej. Votación Hackatón 2024', icon: Icons.event_outlined),
                  ),
                  const SizedBox(height: 16),

                  // Descripción
                  _sectionLabel('Descripción'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _descripcionController,
                    maxLines: 3,
                    style: GoogleFonts.inter(fontSize: 14),
                    decoration: _inputDeco('Describe el propósito del evento...').copyWith(
                      alignLabelWithHint: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Event dates
                  _sectionLabel('Período del evento'),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _buildDateChip(
                        date: _fechaInicio,
                        placeholder: 'Fecha inicio',
                        onTap: () => _seleccionarFecha(context, true),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Icon(Icons.arrow_forward_rounded, size: 14, color: const Color(0xFF9CA3AF)),
                      ),
                      _buildDateChip(
                        date: _fechaFin,
                        placeholder: 'Fecha fin',
                        onTap: () => _seleccionarFecha(context, false),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),
                  Container(height: 1, color: const Color(0xFFE8EBF5)),
                  const SizedBox(height: 20),

                  // Categories header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Votaciones / Categorías',
                            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: const Color(0xFF111827)),
                          ),
                          Text(
                            'Configura quién puede votar en cada categoría',
                            style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF6B7280)),
                          ),
                        ],
                      ),
                      MenuAnchor(
                        builder: (context, controller, child) {
                          return GestureDetector(
                            onTap: () {
                              if (controller.isOpen) controller.close();
                              else controller.open();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                              decoration: BoxDecoration(
                                color: const Color(0xFF6366F1),
                                borderRadius: BorderRadius.circular(100),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.add_rounded, size: 15, color: Colors.white),
                                  const SizedBox(width: 6),
                                  Text('Añadir', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
                                ],
                              ),
                            ),
                          );
                        },
                        menuChildren: [
                          MenuItemButton(
                            onPressed: () => _addCategoriaField(),
                            child: const Text('Nueva categoría'),
                          ),
                          SubmenuButton(
                            menuChildren: [
                              MenuItemButton(
                                onPressed: () => _addCategoriaDesdePlantilla('ESTANDAR'),
                                child: const Text('Estándar'),
                              ),
                              MenuItemButton(
                                onPressed: () => _addCategoriaDesdePlantilla('DISEÑO'),
                                child: const Text('Diseño'),
                              ),
                              MenuItemButton(
                                onPressed: () => _addCategoriaDesdePlantilla('ACADEMICA'),
                                child: const Text('Académica'),
                              ),
                            ],
                            child: const Text('Desde plantilla'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Category cards
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _categorias.length,
                    itemBuilder: (context, index) {
                      final cat = _categorias[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAFAFF),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE0E4FF), width: 1.2),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF6366F1).withOpacity(0.07),
                              blurRadius: 18,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Name + delete
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: cat.controller,
                                      style: GoogleFonts.inter(fontSize: 13),
                                      decoration: _inputDecoSmall('Nombre (ej. Mejor Diseño)', icon: Icons.ballot_outlined),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    onTap: () => _removeCategoriaField(index),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      padding: const EdgeInsets.all(7),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEF4444).withOpacity(0.08),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444), size: 16),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Vote type toggles
                              Text(
                                'Tipos de voto',
                                style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500, color: const Color(0xFF9CA3AF)),
                              ),
                              const SizedBox(height: 7),
                              Wrap(
                                spacing: 8,
                                children: [
                                  _buildVoteToggle(
                                    value: cat.popularHabilitada,
                                    label: 'Popular',
                                    icon: Icons.people_rounded,
                                    color: const Color(0xFF0EA5E9),
                                    bgColor: const Color(0xFFEFF6FF),
                                    onChanged: (v) => setState(() => cat.popularHabilitada = v),
                                  ),
                                  _buildVoteToggle(
                                    value: cat.expertaHabilitada,
                                    label: 'Jurado',
                                    icon: Icons.gavel_rounded,
                                    color: const Color(0xFFD97706),
                                    bgColor: const Color(0xFFFFFBEB),
                                    onChanged: (v) => setState(() => cat.expertaHabilitada = v),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Voting dates
                              Text(
                                'Período de votación',
                                style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500, color: const Color(0xFF9CA3AF)),
                              ),
                              const SizedBox(height: 7),
                              Row(
                                children: [
                                  _buildDateChip(
                                    date: cat.fechaInicioVotacion,
                                    placeholder: 'Inicio',
                                    onTap: () => _seleccionarFechaVotacion(context, true, cat),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 8),
                                    child: Icon(Icons.arrow_forward_rounded, size: 12, color: const Color(0xFF9CA3AF)),
                                  ),
                                  _buildDateChip(
                                    date: cat.fechaFinVotacion,
                                    placeholder: 'Fin',
                                    onTap: () => _seleccionarFechaVotacion(context, false, cat),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Mechanics dropdown
                              Text(
                                'Mecánica de votación',
                                style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500, color: const Color(0xFF9CA3AF)),
                              ),
                              const SizedBox(height: 7),
                              Row(
                                children: [
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      value: cat.tipoMecanica,
                                      style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF111827)),
                                      decoration: InputDecoration(
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(10),
                                          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(10),
                                          borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5),
                                        ),
                                        filled: true,
                                        fillColor: const Color(0xFFF9FAFB),
                                        isDense: true,
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                        prefixIcon: const Icon(Icons.tune_rounded, size: 16, color: Color(0xFF9CA3AF)),
                                      ),
                                      items: [
                                        DropdownMenuItem(value: 'ESTANDAR', child: Text('Estándar (1-10)', style: GoogleFonts.inter(fontSize: 13))),
                                        DropdownMenuItem(value: 'REPARTO', child: Text('Reparto de Puntos', style: GoogleFonts.inter(fontSize: 13))),
                                        DropdownMenuItem(value: 'RANKING', child: Text('Ranking (Top 3)', style: GoogleFonts.inter(fontSize: 13))),
                                        DropdownMenuItem(value: 'MULTICRITERIO', child: Text('Multicriterio', style: GoogleFonts.inter(fontSize: 13))),
                                      ],
                                      onChanged: (val) {
                                        setState(() => cat.tipoMecanica = val!);
                                        if (val == 'MULTICRITERIO') _cargarCriteriosPredefinidos();
                                      },
                                    ),
                                  ),
                                  if (cat.tipoMecanica == 'REPARTO') ...[
                                    const SizedBox(width: 8),
                                    SizedBox(
                                      width: 110,
                                      child: TextField(
                                        controller: cat.puntosController,
                                        keyboardType: TextInputType.number,
                                        style: GoogleFonts.inter(fontSize: 13),
                                        decoration: _inputDecoSmall('Pts máx').copyWith(
                                          labelText: 'Puntos máx',
                                          labelStyle: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF6B7280)),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),

                              if (cat.tipoMecanica == 'MULTICRITERIO')
                                _buildPanelMulticriterio(index),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),

          // Footer divider + action buttons
          Container(height: 1, color: const Color(0xFFE8EBF5)),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF6B7280),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: Text('Cancelar', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500)),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6366F1),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    textStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  onPressed: _guardando ? null : () async {
                    if (_nombreController.text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('El nombre del evento es requerido')));
                      return;
                    }
                    if (_fechaInicio != null && _fechaFin != null && _fechaInicio!.isAfter(_fechaFin!)) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('La fecha de inicio no puede ser posterior a la fecha de fin'),
                          backgroundColor: Colors.red));
                      return;
                    }

                    for (var cat in _categorias) {
                      if (cat.tipoMecanica == 'MULTICRITERIO' && cat.controller.text.trim().isNotEmpty) {
                        if (cat.criteriosMulti.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text('"${cat.controller.text.trim()}" necesita al menos un criterio')));
                          return;
                        }
                        final total = _totalPeso(cat);
                        if ((total - 100.0).abs() > 0.01) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text('Los pesos de "${cat.controller.text.trim()}" deben sumar 100% (actual: ${total.toStringAsFixed(0)}%)')));
                          return;
                        }
                      }
                    }

                    setState(() { _guardando = true; });

                    try {
                      final nuevoEvento = await _eventoService.crearEvento(
                          _nombreController.text,
                          _descripcionController.text,
                          _fechaInicio,
                          _fechaFin);

                      if (nuevoEvento != null) {
                        for (var cat in _categorias) {
                          if (cat.controller.text.trim().isNotEmpty) {
                            int? puntosMaximos = cat.tipoMecanica == 'REPARTO'
                                ? int.tryParse(cat.puntosController.text)
                                : null;

                            if (cat.tipoMecanica == 'REPARTO' && (puntosMaximos == null || puntosMaximos <= 0)) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Debe indicar los puntos para la categoría de Reparto')));
                              setState(() { _guardando = false; });
                              return;
                            }

                            final idVotacion = await _votacionService.crearVotacion(
                              nuevoEvento.id,
                              cat.controller.text.trim(),
                              cat.fechaInicioVotacion ?? DateTime.now(),
                              cat.fechaFinVotacion ?? DateTime.now(),
                              cat.popularHabilitada,
                              cat.expertaHabilitada,
                              cat.tipoMecanica,
                              puntosMaximos,
                            );

                            if (cat.tipoMecanica == 'MULTICRITERIO' && cat.criteriosMulti.isNotEmpty) {
                              final criterios = cat.criteriosMulti.map((f) {
                                final peso = double.tryParse(f.pesoController.text) ?? 0;
                                if (f.esPersonalizado) {
                                  return {
                                    'nombre': f.nombreController.text.trim(),
                                    'valorMin': double.tryParse(f.valorMinController.text) ?? 0,
                                    'valorMax': double.tryParse(f.valorMaxController.text) ?? 10,
                                    'peso': peso,
                                  };
                                } else {
                                  return {
                                    'idCriterio': f.idCriterio,
                                    'peso': peso,
                                  };
                                }
                              }).toList();
                              await _votacionService.asignarCriterios(idVotacion, criterios);
                            }
                          }
                        }
                      }
                      if (mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('¡Evento guardado!')));
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text('Error: $e'),
                            backgroundColor: Colors.red));
                      }
                    } finally {
                      if (mounted) setState(() { _guardando = false; });
                    }
                  },
                  icon: _guardando
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.check_rounded, size: 16),
                  label: Text('Guardar Evento', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
