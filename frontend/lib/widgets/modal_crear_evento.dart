import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/evento_service.dart';
import '../services/votacion_service.dart';
import '../services/criterio_service.dart';
import '../models/criterio_dto.dart';
import '../models/criterio_fila_data.dart';
import 'app_dialog.dart';
import 'date_picker_helper.dart';

class CategoriaItem {
  TextEditingController controller;
  bool popularHabilitada;
  bool expertaHabilitada;
  DateTime? fechaInicioVotacion;
  DateTime? fechaFinVotacion;
  String tipoMecanica;
  TextEditingController puntosController;
  List<CriterioFilaData> criteriosMulti;
  bool isExpanded;
  bool permiteAutovoto;
  bool comentariosObligatorios;

  CategoriaItem({
    required this.controller,
    this.popularHabilitada = true,
    this.expertaHabilitada = false,
    this.fechaInicioVotacion,
    this.fechaFinVotacion,
    this.tipoMecanica = 'ESTANDAR',
    TextEditingController? puntosController,
    List<CriterioFilaData>? criteriosMulti,
    this.isExpanded = true,
    this.permiteAutovoto = true,
    this.comentariosObligatorios = false,
  })  : puntosController = puntosController ?? TextEditingController(),
        criteriosMulti = criteriosMulti ?? [];
}

class ModalCrearEvento extends StatefulWidget {
  const ModalCrearEvento({super.key});

  @override
  State<ModalCrearEvento> createState() => _ModalCrearEventoState();
}

class _ModalCrearEventoState extends State<ModalCrearEvento>
    with TickerProviderStateMixin {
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
  bool _showAddMenu = false;

  late AnimationController _bgController;

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _bgController.dispose();
    _nombreController.dispose();
    _descripcionController.dispose();
    for (final cat in _categorias) {
      cat.controller.dispose();
      cat.puntosController.dispose();
      for (final f in cat.criteriosMulti) f.dispose();
    }
    super.dispose();
  }

  // ─── Lógica de fechas ────────────────────────────────────────────────────

  Future<void> _seleccionarFecha(BuildContext context, bool esInicio) async {
    final picked = await mostrarSelectorFechaHora(
      context,
      initialDate: (esInicio ? _fechaInicio : _fechaFin) ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2050),
      dateHelpText: esInicio ? 'Inicio del evento' : 'Fin del evento',
      timeHelpText: esInicio ? 'Hora de inicio' : 'Hora de fin',
    );
    if (picked == null || !mounted) return;
    final ni = esInicio ? picked : _fechaInicio;
    final nf = esInicio ? _fechaFin : picked;
    if (ni != null && nf != null && ni.isAfter(nf)) {
      if (!mounted) return;
      mostrarAlerta(context, 'La fecha de inicio no puede ser posterior a la fecha de fin.', esError: true);
      return;
    }
    setState(() { if (esInicio) _fechaInicio = picked; else _fechaFin = picked; });
  }

  Future<void> _seleccionarFechaVotacion(
      BuildContext context, bool esInicio, CategoriaItem cat) async {
    final picked = await mostrarSelectorFechaHora(
      context,
      initialDate: (esInicio ? cat.fechaInicioVotacion : cat.fechaFinVotacion) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      dateHelpText: esInicio ? 'Inicio de la votación' : 'Fin de la votación',
      timeHelpText: esInicio ? 'Hora de inicio' : 'Hora de fin',
    );
    if (picked == null || !mounted) return;
    final ni = esInicio ? picked : cat.fechaInicioVotacion;
    final nf = esInicio ? cat.fechaFinVotacion : picked;
    if (ni != null && nf != null && ni.isAfter(nf)) {
      if (!mounted) return;
      mostrarAlerta(context, 'El inicio de la votación no puede ser posterior a su fin.', esError: true);
      return;
    }
    if (ni != null && _fechaInicio != null && ni.isBefore(_fechaInicio!)) {
      if (!mounted) return;
      mostrarAlerta(context, 'La votación no puede comenzar antes que el evento.', esError: true);
      return;
    }
    if (nf != null && _fechaFin != null && nf.isAfter(_fechaFin!)) {
      if (!mounted) return;
      mostrarAlerta(context, 'La votación no puede finalizar después que el evento.', esError: true);
      return;
    }
    setState(() { if (esInicio) cat.fechaInicioVotacion = picked; else cat.fechaFinVotacion = picked; });
  }

  // ─── Gestión de categorías ───────────────────────────────────────────────

  void _addCategoriaField() {
    setState(() {
      _showAddMenu = false;
      _categorias.insert(0, CategoriaItem(
        controller: TextEditingController(),
        fechaInicioVotacion: _fechaInicio,
        fechaFinVotacion: _fechaFin,
        isExpanded: true,
      ));
    });
  }

  void _addCategoriaDesdePlantilla(String tipo) {
    final List<CategoriaItem> plantilla;
    switch (tipo) {
      case 'ESTANDAR':
        plantilla = [
          CategoriaItem(controller: TextEditingController(text: 'Innovación'), tipoMecanica: 'ESTANDAR', popularHabilitada: true, expertaHabilitada: true, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin, isExpanded: false),
          CategoriaItem(controller: TextEditingController(text: 'Técnica'), tipoMecanica: 'ESTANDAR', popularHabilitada: false, expertaHabilitada: true, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin, isExpanded: false),
          CategoriaItem(controller: TextEditingController(text: 'Presentación'), tipoMecanica: 'ESTANDAR', popularHabilitada: true, expertaHabilitada: false, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin, isExpanded: false),
        ];
        break;
      case 'DISEÑO':
        plantilla = [
          CategoriaItem(controller: TextEditingController(text: 'Estética'), tipoMecanica: 'ESTANDAR', popularHabilitada: true, expertaHabilitada: true, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin, isExpanded: false),
          CategoriaItem(controller: TextEditingController(text: 'Experiencia de usuario (UX)'), tipoMecanica: 'ESTANDAR', popularHabilitada: false, expertaHabilitada: true, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin, isExpanded: false),
        ];
        break;
      default: // ACADEMICA
        plantilla = [
          CategoriaItem(controller: TextEditingController(text: 'Eficiencia'), tipoMecanica: 'ESTANDAR', popularHabilitada: false, expertaHabilitada: true, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin, isExpanded: false),
          CategoriaItem(controller: TextEditingController(text: 'Diseño de código'), tipoMecanica: 'ESTANDAR', popularHabilitada: false, expertaHabilitada: true, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin, isExpanded: false),
          CategoriaItem(controller: TextEditingController(text: 'Impacto social'), tipoMecanica: 'ESTANDAR', popularHabilitada: true, expertaHabilitada: false, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin, isExpanded: false),
        ];
    }
    setState(() { _showAddMenu = false; _categorias.insertAll(0, plantilla); });
  }

  void _removeCategoriaField(int index) {
    setState(() {
      for (final f in _categorias[index].criteriosMulti) f.dispose();
      _categorias[index].controller.dispose();
      _categorias.removeAt(index);
    });
  }

  Future<void> _cargarCriteriosPredefinidos() async {
    if (_criteriosPredefinidos.isNotEmpty || _cargandoCriterios) return;
    setState(() => _cargandoCriterios = true);
    try {
      final c = await _criterioService.obtenerCriteriosPredefinidos();
      if (mounted) setState(() { _criteriosPredefinidos = c; _cargandoCriterios = false; });
    } catch (_) {
      if (mounted) setState(() => _cargandoCriterios = false);
    }
  }

  double _totalPeso(CategoriaItem cat) =>
      cat.criteriosMulti.fold(0.0, (s, f) => s + (double.tryParse(f.pesoController.text) ?? 0.0));

  String _formatDate(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')} '
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  // ─── Componentes reutilizables ───────────────────────────────────────────

  Widget _dateChip({required DateTime? date, required String placeholder, required VoidCallback onTap}) {
    final has = date != null;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: has ? const Color(0xFFEEF2FF) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: has ? const Color(0xFF6366F1) : const Color(0xFFE5E7EB), width: has ? 1.5 : 1.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.calendar_today_rounded, size: 12, color: has ? const Color(0xFF6366F1) : const Color(0xFF9CA3AF)),
            const SizedBox(width: 6),
            Text(has ? _formatDate(date!) : placeholder,
                style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500,
                    color: has ? const Color(0xFF6366F1) : const Color(0xFF6B7280))),
          ],
        ),
      ),
    );
  }

  Widget _voteToggle({required bool value, required String label, required IconData icon, required Color color, required Color bgColor, required Function(bool) onChanged}) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: value ? bgColor : Colors.white,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: value ? color : const Color(0xFFE5E7EB), width: value ? 1.5 : 1.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: value ? color : const Color(0xFF9CA3AF)),
            const SizedBox(width: 5),
            Text(label, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600,
                color: value ? color : const Color(0xFF6B7280))),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDeco(String hint, {IconData? icon}) => InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF9CA3AF)),
    prefixIcon: icon != null ? Icon(icon, size: 16, color: const Color(0xFF9CA3AF)) : null,
    filled: true,
    fillColor: Colors.white,
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE5E7EB), width: 1.2)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
    isDense: true,
  );

  InputDecoration _inputDecoSm(String hint, {String? suffix}) => InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF9CA3AF)),
    suffixText: suffix,
    filled: true, fillColor: Colors.white,
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    isDense: true,
  );

  // ─── Header animado (ancho completo) ─────────────────────────────────────

  Widget _buildHeader() {
    return AnimatedBuilder(
      animation: _bgController,
      builder: (context, _) {
        final t = _bgController.value * 2 * math.pi;
        final fy = math.sin(t) * 16;
        final fx = math.cos(t) * 12;
        final ga = t * 0.2;
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 20, 20, 18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(math.cos(ga) * 0.8, math.sin(ga) * 0.6),
              end: Alignment(-math.cos(ga) * 0.8, -math.sin(ga) * 0.6),
              colors: const [Color(0xFFEEF2FF), Color(0xFFF5F0FF), Color(0xFFFDF4FF)],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: const Border(bottom: BorderSide(color: Color(0xFFE0E4FF), width: 1)),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(top: -28 + fy, right: 55 + fx,
                  child: _orb(86, const Color(0xFF6366F1), 0.16)),
              Positioned(top: 4 + fy * 0.6, right: -8 + fx * 0.8,
                  child: _orb(60, const Color(0xFFEC4899), 0.13)),
              Positioned(top: -12 + fy * 0.3, right: 128 + fx * 0.4,
                  child: _orb(42, const Color(0xFF2DD4BF), 0.11)),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: const [Color(0xFF6366F1), Color(0xFFEC4899)],
                        begin: Alignment(math.cos(t), math.sin(t)),
                        end: Alignment(math.cos(t + math.pi), math.sin(t + math.pi)),
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [BoxShadow(color: const Color(0xFF6366F1).withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 3))],
                    ),
                    child: const Icon(Icons.event_rounded, color: Colors.white, size: 19),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Crear Nuevo Evento',
                            style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w800, color: const Color(0xFF111827))),
                        Text('Rellena la info del evento y añade sus categorías de votación',
                            style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF6B7280))),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.7), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE5E7EB))),
                      child: const Icon(Icons.close_rounded, size: 16, color: Color(0xFF6B7280)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _orb(double size, Color color, double opacity) => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(colors: [color.withOpacity(opacity), color.withOpacity(0)]),
    ),
  );

  // ─── Columna izquierda: info del evento ──────────────────────────────────

  Widget _buildLeftColumn() {
    return Container(
      width: 290,
      decoration: const BoxDecoration(
        color: Color(0xFFFAFBFF),
        border: Border(right: BorderSide(color: Color(0xFFE8EBF5), width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel('Nombre del evento'),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _nombreController,
                    style: GoogleFonts.inter(fontSize: 13),
                    decoration: _inputDeco('ej. Hackathon 2025', icon: Icons.event_outlined),
                  ),
                  const SizedBox(height: 14),

                  _fieldLabel('Descripción'),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _descripcionController,
                    maxLines: 3,
                    style: GoogleFonts.inter(fontSize: 13),
                    decoration: _inputDeco('Describe el propósito...').copyWith(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                    ),
                  ),
                  const SizedBox(height: 14),

                  _fieldLabel('Período del evento'),
                  const SizedBox(height: 8),
                  _dateChip(date: _fechaInicio, placeholder: 'Fecha inicio', onTap: () => _seleccionarFecha(context, true)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.south_rounded, size: 12, color: Color(0xFFD1D5DB)),
                      const SizedBox(width: 6),
                      Text('hasta', style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF9CA3AF))),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _dateChip(date: _fechaFin, placeholder: 'Fecha fin', onTap: () => _seleccionarFecha(context, false)),
                ],
              ),
            ),
          ),

          // Tip card en la parte baja de la columna izquierda
          _buildTipCard(),
        ],
      ),
    );
  }

  Widget _fieldLabel(String text) => Text(text,
      style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF374151)));

  Widget _buildTipCard() {
    return AnimatedBuilder(
      animation: _bgController,
      builder: (context, _) {
        final t = _bgController.value * 2 * math.pi;
        return Container(
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(math.cos(t * 0.4) * 0.8, -0.5),
              end: Alignment(-math.cos(t * 0.4) * 0.8, 0.5),
              colors: const [Color(0xFFEEF2FF), Color(0xFFF5F3FF)],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.15)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: const Color(0xFF6366F1).withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.auto_awesome_rounded, size: 13, color: Color(0xFF6366F1)),
                  ),
                  const SizedBox(width: 8),
                  Text('Tip', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF6366F1))),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Puedes crear el evento sin categorías y añadirlas después desde el panel de administración.',
                style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF6B7280), height: 1.5),
              ),
              if (_categorias.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: const Color(0xFF6366F1).withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.ballot_outlined, size: 12, color: Color(0xFF6366F1)),
                      const SizedBox(width: 6),
                      Text('${_categorias.length} categoría${_categorias.length != 1 ? 's' : ''} lista${_categorias.length != 1 ? 's' : ''}',
                          style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: const Color(0xFF6366F1))),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  // ─── Columna derecha: categorías ─────────────────────────────────────────

  Widget _buildRightColumn() {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header fijo de la columna
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Categorías de votación',
                          style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF111827))),
                      Text('${_categorias.length} añadida${_categorias.length != 1 ? 's' : ''}',
                          style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF9CA3AF))),
                    ],
                  ),
                ),
                // Botón añadir
                GestureDetector(
                  onTap: () => setState(() => _showAddMenu = !_showAddMenu),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                    decoration: BoxDecoration(
                      color: _showAddMenu ? Colors.white : const Color(0xFF6366F1),
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(color: _showAddMenu ? const Color(0xFF6366F1) : Colors.transparent, width: 1.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedRotation(
                          turns: _showAddMenu ? 0.125 : 0,
                          duration: const Duration(milliseconds: 220),
                          child: Icon(Icons.add_rounded, size: 14,
                              color: _showAddMenu ? const Color(0xFF6366F1) : Colors.white),
                        ),
                        const SizedBox(width: 5),
                        Text('Añadir',
                            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600,
                                color: _showAddMenu ? const Color(0xFF6366F1) : Colors.white)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Panel de añadir (animado)
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            child: _showAddMenu ? _buildAddMenuPanel() : const SizedBox(width: double.infinity, height: 0),
          ),

          const SizedBox(height: 10),
          Container(height: 1, color: const Color(0xFFEEF2FF), margin: const EdgeInsets.symmetric(horizontal: 18)),
          const SizedBox(height: 8),

          // Lista de categorías (scrollable)
          Expanded(
            child: _categorias.isEmpty
                ? _buildEmptyCategories()
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: _categorias.length,
                    itemBuilder: (_, i) => _buildCategoryCard(i),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCategories() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFFEEF2FF), shape: BoxShape.circle),
            child: const Icon(Icons.ballot_outlined, size: 28, color: Color(0xFF6366F1)),
          ),
          const SizedBox(height: 12),
          Text('Sin categorías', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF374151))),
          const SizedBox(height: 4),
          Text('Pulsa "Añadir" o elige una plantilla', style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF9CA3AF))),
        ],
      ),
    );
  }

  // ─── Panel de añadir (menú custom) ───────────────────────────────────────

  Widget _buildAddMenuPanel() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE0E4FF), width: 1.2),
        boxShadow: [BoxShadow(color: const Color(0xFF6366F1).withOpacity(0.07), blurRadius: 16, offset: const Offset(0, 4))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Nueva vacía
          InkWell(
            onTap: _addCategoriaField,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: const Color(0xFF6366F1).withOpacity(0.1), borderRadius: BorderRadius.circular(9)),
                    child: const Icon(Icons.add_circle_outline_rounded, size: 16, color: Color(0xFF6366F1)),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Nueva categoría vacía', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF111827))),
                        Text('Configura manualmente', style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF9CA3AF))),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF9CA3AF)),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFEEF2FF)),
          // Plantillas
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Desde plantilla', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w600, color: const Color(0xFF9CA3AF), letterSpacing: 0.4)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _plantillaChip('Estándar', 'ESTANDAR', Icons.bar_chart_rounded, const Color(0xFF6366F1), '3 cats'),
                    const SizedBox(width: 7),
                    _plantillaChip('Diseño', 'DISEÑO', Icons.palette_rounded, const Color(0xFFEC4899), '2 cats'),
                    const SizedBox(width: 7),
                    _plantillaChip('Académica', 'ACADEMICA', Icons.school_rounded, const Color(0xFF2DD4BF), '3 cats'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _plantillaChip(String label, String tipo, IconData icon, Color color, String sub) {
    return Expanded(
      child: GestureDetector(
        onTap: () => _addCategoriaDesdePlantilla(tipo),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: color.withOpacity(0.07),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withOpacity(0.22), width: 1.2),
          ),
          child: Column(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(height: 4),
              Text(label, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
              Text(sub, style: GoogleFonts.inter(fontSize: 10, color: color.withOpacity(0.65))),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Selector de mecánica (pills 2×2) ───────────────────────────────────

  Widget _mechanicsSelector(CategoriaItem cat) {
    const options = [
      ('ESTANDAR',      'Estándar',      Icons.bar_chart_rounded,        Color(0xFF6366F1)),
      ('REPARTO',       'Reparto',        Icons.currency_exchange_rounded, Color(0xFF8B5CF6)),
      ('RANKING',       'Ranking',        Icons.emoji_events_rounded,      Color(0xFFD97706)),
      ('MULTICRITERIO', 'Multicriterio',  Icons.tune_rounded,              Color(0xFFEC4899)),
    ];
    return Column(
      children: [
        Row(children: [
          _mechOption(cat, options[0]),
          const SizedBox(width: 7),
          _mechOption(cat, options[1]),
        ]),
        const SizedBox(height: 7),
        Row(children: [
          _mechOption(cat, options[2]),
          const SizedBox(width: 7),
          _mechOption(cat, options[3]),
        ]),
      ],
    );
  }

  Widget _mechOption(CategoriaItem cat,
      (String, String, IconData, Color) opt) {
    final selected = cat.tipoMecanica == opt.$1;
    final color = opt.$4;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => cat.tipoMecanica = opt.$1);
          if (opt.$1 == 'MULTICRITERIO') _cargarCriteriosPredefinidos();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? color.withOpacity(0.09) : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? color : const Color(0xFFE5E7EB),
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(opt.$3, size: 14,
                  color: selected ? color : const Color(0xFF9CA3AF)),
              const SizedBox(width: 7),
              Flexible(
                child: Text(opt.$2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? color : const Color(0xFF6B7280),
                    )),
              ),
              if (selected) ...[
                const Spacer(),
                Container(
                  width: 6, height: 6,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ─── Tarjeta de categoría colapsable ─────────────────────────────────────

  Widget _buildCategoryCard(int index) {
    final cat = _categorias[index];
    final exp = cat.isExpanded;

    Color mc;
    switch (cat.tipoMecanica) {
      case 'REPARTO': mc = const Color(0xFF8B5CF6); break;
      case 'RANKING': mc = const Color(0xFFD97706); break;
      case 'MULTICRITERIO': mc = const Color(0xFFEC4899); break;
      default: mc = const Color(0xFF6366F1);
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: exp ? Colors.white : const Color(0xFFFAFBFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: exp ? const Color(0xFF6366F1).withOpacity(0.22) : const Color(0xFFE5E7EB), width: exp ? 1.5 : 1.0),
        boxShadow: exp ? [BoxShadow(color: const Color(0xFF6366F1).withOpacity(0.07), blurRadius: 12, offset: const Offset(0, 3))] : [],
      ),
      child: Column(
        children: [
          // ── Cabecera siempre visible ──
          InkWell(
            onTap: () => setState(() => cat.isExpanded = !cat.isExpanded),
            borderRadius: exp
                ? const BorderRadius.vertical(top: Radius.circular(14))
                : BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(11, 10, 9, 10),
              child: Row(
                children: [
                  Container(
                    width: 24, height: 24,
                    decoration: BoxDecoration(color: mc.withOpacity(0.12), borderRadius: BorderRadius.circular(7)),
                    child: Center(child: Text('${_categorias.length - index}',
                        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w800, color: mc))),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      cat.controller.text.isEmpty
                          ? (exp ? 'Nueva categoría...' : 'Sin nombre')
                          : cat.controller.text,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: cat.controller.text.isEmpty
                            ? const Color(0xFF9CA3AF)
                            : const Color(0xFF111827),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (!exp) ...[
                    _miniTag(cat.tipoMecanica, mc),
                    const SizedBox(width: 4),
                    if (cat.popularHabilitada) _iconTag(Icons.people_rounded, const Color(0xFF0EA5E9), const Color(0xFFEFF6FF)),
                    if (cat.expertaHabilitada) ...[const SizedBox(width: 3), _iconTag(Icons.gavel_rounded, const Color(0xFFD97706), const Color(0xFFFFFBEB))],
                    const SizedBox(width: 6),
                  ],
                  AnimatedRotation(
                    turns: exp ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(Icons.keyboard_arrow_down_rounded, size: 16,
                        color: exp ? const Color(0xFF6366F1) : const Color(0xFFBBBFCA)),
                  ),
                  const SizedBox(width: 3),
                  InkWell(
                    onTap: () => _removeCategoriaField(index),
                    borderRadius: BorderRadius.circular(7),
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(color: const Color(0xFFEF4444).withOpacity(0.07), borderRadius: BorderRadius.circular(7)),
                      child: const Icon(Icons.close_rounded, color: Color(0xFFEF4444), size: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Cuerpo expandible ──
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            child: exp
                ? Container(
                    decoration: const BoxDecoration(
                        border: Border(top: BorderSide(color: Color(0xFFEEF2FF)))),
                    padding: const EdgeInsets.fromLTRB(12, 11, 12, 13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Nombre de la categoría
                        _fieldLabel('Nombre de la categoría'),
                        const SizedBox(height: 7),
                        TextField(
                          controller: cat.controller,
                          style: GoogleFonts.inter(fontSize: 13),
                          onChanged: (_) => setState(() {}),
                          decoration: _inputDeco('ej. Mejor Diseño, Innovación...', icon: Icons.ballot_outlined),
                        ),
                        const SizedBox(height: 13),

                        // Tipos de voto
                        _sectionMini('Tipos de voto'),
                        const SizedBox(height: 6),
                        Wrap(spacing: 6, children: [
                          _voteToggle(value: cat.popularHabilitada, label: 'Público', icon: Icons.people_rounded, color: const Color(0xFF0EA5E9), bgColor: const Color(0xFFEFF6FF), onChanged: (v) => setState(() => cat.popularHabilitada = v)),
                          _voteToggle(value: cat.expertaHabilitada, label: 'Jurado', icon: Icons.gavel_rounded, color: const Color(0xFFD97706), bgColor: const Color(0xFFFFFBEB), onChanged: (v) => setState(() => cat.expertaHabilitada = v)),
                        ]),
                        const SizedBox(height: 11),

                        // Reglas específicas
                        _sectionMini('Reglas específicas'),
                        const SizedBox(height: 6),
                        Wrap(spacing: 6, runSpacing: 6, children: [
                          _voteToggle(value: cat.permiteAutovoto, label: 'AutoVoto', icon: Icons.how_to_vote_rounded, color: const Color(0xFF2DD4BF), bgColor: const Color(0xFFF0FDFA), onChanged: (v) => setState(() => cat.permiteAutovoto = v)),
                          _voteToggle(value: cat.comentariosObligatorios, label: 'Comentarios', icon: Icons.comment_rounded, color: const Color(0xFFEC4899), bgColor: const Color(0xFFFDF2F8), onChanged: (v) => setState(() => cat.comentariosObligatorios = v)),
                        ]),
                        const SizedBox(height: 11),

                        // Período de votación
                        _sectionMini('Período de votación'),
                        const SizedBox(height: 6),
                        Row(children: [
                          _dateChip(date: cat.fechaInicioVotacion, placeholder: 'Inicio votación', onTap: () => _seleccionarFechaVotacion(context, true, cat)),
                          Padding(padding: const EdgeInsets.symmetric(horizontal: 7), child: Icon(Icons.arrow_forward_rounded, size: 11, color: const Color(0xFF9CA3AF))),
                          _dateChip(date: cat.fechaFinVotacion, placeholder: 'Fin votación', onTap: () => _seleccionarFechaVotacion(context, false, cat)),
                        ]),
                        const SizedBox(height: 11),

                        // Mecánica
                        _sectionMini('Mecánica de votación'),
                        const SizedBox(height: 8),
                        _mechanicsSelector(cat),
                        if (cat.tipoMecanica == 'REPARTO') ...[
                          const SizedBox(height: 8),
                          Row(children: [
                            const Icon(Icons.toll_rounded, size: 13, color: Color(0xFF8B5CF6)),
                            const SizedBox(width: 6),
                            Text('Puntos a repartir:', style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF6B7280))),
                            const SizedBox(width: 8),
                            SizedBox(width: 110, child: TextField(
                              controller: cat.puntosController,
                              keyboardType: TextInputType.number,
                              style: GoogleFonts.inter(fontSize: 12),
                              decoration: _inputDecoSm('ej. 100'),
                            )),
                          ]),
                        ],

                        if (cat.tipoMecanica == 'MULTICRITERIO')
                          _buildMulticriterioPanel(index),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity, height: 0),
          ),
        ],
      ),
    );
  }

  Widget _miniTag(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(5)),
    child: Text(label, style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w700, color: color)),
  );

  Widget _iconTag(IconData icon, Color color, Color bg) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(5)),
    child: Icon(icon, size: 10, color: color),
  );

  Widget _sectionMini(String text) => Text(text,
      style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w600, color: const Color(0xFF9CA3AF), letterSpacing: 0.2));

  // ─── Panel multicriterio ─────────────────────────────────────────────────

  Widget _buildMulticriterioPanel(int catIndex) {
    final cat = _categorias[catIndex];
    final total = _totalPeso(cat);
    final valid = (total - 100.0).abs() < 0.01;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _sectionMini('Criterios de evaluación'),
            GestureDetector(
              onTap: _cargandoCriterios ? null : () => setState(() => cat.criteriosMulti.add(CriterioFilaData())),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFFEEF2FF), borderRadius: BorderRadius.circular(100)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.add_rounded, size: 11, color: Color(0xFF6366F1)),
                  const SizedBox(width: 3),
                  Text('Criterio', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w600, color: const Color(0xFF6366F1))),
                ]),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ...List.generate(cat.criteriosMulti.length, (i) {
          final fila = cat.criteriosMulti[i];
          final items = [
            ..._criteriosPredefinidos.map((c) => DropdownMenuItem<String>(value: c.id.toString(), child: Text(c.nombre, style: const TextStyle(fontSize: 12)))),
            const DropdownMenuItem<String>(value: '__nuevo__', child: Text('+ Nuevo', style: TextStyle(fontSize: 12, color: Color(0xFF6366F1)))),
          ];
          final dv = fila.esPersonalizado ? '__nuevo__' : (fila.idCriterio != null ? fila.idCriterio.toString() : null);
          return Container(
            margin: const EdgeInsets.only(bottom: 7),
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(color: const Color(0xFFFAFBFF), borderRadius: BorderRadius.circular(9), border: Border.all(color: const Color(0xFFE5E7EB))),
            child: Column(children: [
              Row(children: [
                Expanded(
                  flex: 3,
                  child: DropdownButtonFormField<String>(
                    value: dv,
                    hint: Text('Criterio', style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF9CA3AF))),
                    style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF111827)),
                    decoration: InputDecoration(
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5)),
                      filled: true, fillColor: Colors.white, isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                    ),
                    items: items,
                    onChanged: (val) => setState(() {
                      if (val == '__nuevo__') { fila.esPersonalizado = true; fila.idCriterio = null; }
                      else { fila.esPersonalizado = false; fila.idCriterio = int.tryParse(val ?? ''); }
                    }),
                  ),
                ),
                const SizedBox(width: 7),
                SizedBox(width: 62, child: TextField(controller: fila.pesoController, keyboardType: TextInputType.number, style: GoogleFonts.inter(fontSize: 11), decoration: _inputDecoSm('0', suffix: '%'), onChanged: (_) => setState(() {}))),
                const SizedBox(width: 4),
                InkWell(
                  onTap: () => setState(() { fila.dispose(); cat.criteriosMulti.removeAt(i); }),
                  borderRadius: BorderRadius.circular(7),
                  child: Container(padding: const EdgeInsets.all(5), decoration: BoxDecoration(color: const Color(0xFFEF4444).withOpacity(0.08), borderRadius: BorderRadius.circular(7)), child: const Icon(Icons.remove_rounded, color: Color(0xFFEF4444), size: 13)),
                ),
              ]),
              if (fila.esPersonalizado) ...[
                const SizedBox(height: 7),
                Row(children: [
                  Expanded(flex: 3, child: TextField(controller: fila.nombreController, style: GoogleFonts.inter(fontSize: 11), decoration: _inputDecoSm('Nombre criterio'))),
                  const SizedBox(width: 7),
                  SizedBox(width: 54, child: TextField(controller: fila.valorMinController, keyboardType: TextInputType.number, style: GoogleFonts.inter(fontSize: 11), decoration: _inputDecoSm('Mín'))),
                  const SizedBox(width: 7),
                  SizedBox(width: 54, child: TextField(controller: fila.valorMaxController, keyboardType: TextInputType.number, style: GoogleFonts.inter(fontSize: 11), decoration: _inputDecoSm('Máx'))),
                ]),
              ],
            ]),
          );
        }),
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            color: valid ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: valid ? const Color(0xFF059669) : const Color(0xFFEF4444)),
          ),
          child: Row(children: [
            Icon(valid ? Icons.check_circle_rounded : Icons.error_rounded, size: 12, color: valid ? const Color(0xFF059669) : const Color(0xFFEF4444)),
            const SizedBox(width: 5),
            Text('Pesos: ${total.toStringAsFixed(0)}% / 100%${valid ? '' : '  — debe ser 100%'}',
                style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w500, color: valid ? const Color(0xFF059669) : const Color(0xFFEF4444))),
          ]),
        ),
      ],
    );
  }

  // ─── Build principal ─────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;

    return Container(
      width: 860,
      height: screenH * 0.82,
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.92),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE0E4FF), width: 1.2),
        boxShadow: [
          BoxShadow(color: const Color(0xFF6366F1).withOpacity(0.13), blurRadius: 60, offset: const Offset(0, 20)),
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          // ── Header animado (full width) ──
          _buildHeader(),

          // ── Dos columnas ──
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildLeftColumn(),
                _buildRightColumn(),
              ],
            ),
          ),

          // ── Footer ──
          Container(height: 1, color: const Color(0xFFE8EBF5)),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 11, 20, 14),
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
                  ),
                  onPressed: _guardando ? null : _guardarEvento,
                  icon: _guardando
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.check_rounded, size: 15),
                  label: Text('Guardar Evento', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Lógica de guardado ──────────────────────────────────────────────────

  Future<void> _guardarEvento() async {
    if (_nombreController.text.trim().isEmpty) {
      mostrarAlerta(context, 'El nombre del evento es obligatorio.', esError: true);
      return;
    }
    if (_fechaInicio != null && _fechaFin != null && !_fechaInicio!.isBefore(_fechaFin!)) {
      mostrarAlerta(context, 'La fecha de inicio del evento debe ser anterior a la fecha de fin.', esError: true);
      return;
    }
    
    // Validación estricta de todas las categorías antes de llamar al backend
    for (int i = 0; i < _categorias.length; i++) {
      final cat = _categorias[i];
      final nombreCat = cat.controller.text.trim();
      
      if (nombreCat.isEmpty) {
        mostrarAlerta(context, 'La categoría #${i + 1} no tiene nombre.', esError: true);
        return;
      }

      final inicioVoto = cat.fechaInicioVotacion ?? _fechaInicio ?? DateTime.now();
      final finVoto = cat.fechaFinVotacion ?? _fechaFin ?? inicioVoto.add(const Duration(days: 7));

      if (!inicioVoto.isBefore(finVoto)) {
        mostrarAlerta(context, 'En la categoría "$nombreCat", la fecha de inicio debe ser anterior a su fin.', esError: true);
        return;
      }
      
      if (cat.tipoMecanica == 'REPARTO') {
        int? puntos = int.tryParse(cat.puntosController.text);
        if (puntos == null || puntos <= 0) {
          mostrarAlerta(context, 'Indica los puntos a repartir para la categoría "$nombreCat".', esError: true);
          return;
        }
      }
      
      if (cat.tipoMecanica == 'MULTICRITERIO') {
        if (cat.criteriosMulti.isEmpty) {
          mostrarAlerta(context, 'La categoría "$nombreCat" necesita al menos un criterio.', esError: true);
          return;
        }
        final total = _totalPeso(cat);
        if ((total - 100.0).abs() > 0.01) {
          mostrarAlerta(context, 'Los pesos de "$nombreCat" deben sumar 100% (actual: ${total.toStringAsFixed(0)}%).', esError: true);
          return;
        }
        for (int j = 0; j < cat.criteriosMulti.length; j++) {
          final crit = cat.criteriosMulti[j];
          if (crit.esPersonalizado) {
            if (crit.nombreController.text.trim().isEmpty) {
              mostrarAlerta(context, 'Un criterio personalizado en "$nombreCat" no tiene nombre.', esError: true);
              return;
            }
          } else {
            if (crit.idCriterio == null) {
              mostrarAlerta(context, 'Hay un criterio sin seleccionar en "$nombreCat".', esError: true);
              return;
            }
          }
        }
      }
    }

    setState(() => _guardando = true);
    try {
      final nuevoEvento = await _eventoService.crearEvento(
          _nombreController.text.trim(), _descripcionController.text.trim(), _fechaInicio, _fechaFin);

      if (nuevoEvento != null) {
        try {
          for (final cat in _categorias) {
            int? puntos = cat.tipoMecanica == 'REPARTO' ? int.tryParse(cat.puntosController.text) : null;
            
            final inicioVoto = cat.fechaInicioVotacion ?? _fechaInicio ?? DateTime.now();
            final finVoto = cat.fechaFinVotacion ?? _fechaFin ?? inicioVoto.add(const Duration(days: 7));

            final idVotacion = await _votacionService.crearVotacion(
              nuevoEvento.id, cat.controller.text.trim(),
              inicioVoto,
              finVoto,
              cat.popularHabilitada, cat.expertaHabilitada, cat.tipoMecanica, puntos,
              permiteAutovoto: cat.permiteAutovoto,
              comentariosObligatorios: cat.comentariosObligatorios,
            );
            if (cat.tipoMecanica == 'MULTICRITERIO' && cat.criteriosMulti.isNotEmpty) {
              final criterios = cat.criteriosMulti.map((f) {
                final peso = double.tryParse(f.pesoController.text) ?? 0;
                if (f.esPersonalizado) {
                  return {'nombre': f.nombreController.text.trim(), 'valorMin': double.tryParse(f.valorMinController.text) ?? 0, 'valorMax': double.tryParse(f.valorMaxController.text) ?? 10, 'peso': peso};
                } else {
                  return {'idCriterio': f.idCriterio, 'peso': peso};
                }
              }).toList();
              await _votacionService.asignarCriterios(idVotacion, criterios);
            }
          }
        } catch (e) {
          // Si falla al crear las votaciones, eliminamos el evento para hacer un rollback manual
          try {
            await _eventoService.eliminarEvento(nuevoEvento.id);
          } catch (deleteError) {
            print('Error en rollback de evento: $deleteError');
          }
          throw Exception('No se pudieron guardar las categorías, evento cancelado. Detalle: $e');
        }
      }
      if (mounted) {
        Navigator.pop(context, _nombreController.text.trim());
      }
    } catch (e) {
      if (mounted) mostrarAlerta(context, 'No se pudo guardar el evento. Inténtalo de nuevo.\n\nDetalle: $e', esError: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }
}
