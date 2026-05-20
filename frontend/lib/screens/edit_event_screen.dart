import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/evento_service.dart';
import '../services/votacion_service.dart';
import '../services/criterio_service.dart';
import '../models/EventoDTO.dart';
import '../models/ParticipanteDTO.dart';
import '../models/criterio_dto.dart';
import '../models/criterio_fila_data.dart';
import '../widgets/modal_asignar_usuario.dart';
import '../services/categoria_service.dart';

class EditEventScreen extends StatefulWidget {
  final int idEvento;
  const EditEventScreen({super.key, required this.idEvento});

  @override
  State<EditEventScreen> createState() => _EditEventScreenState();
}

class _EditEventScreenState extends State<EditEventScreen> with TickerProviderStateMixin {
  final _eventoService = EventoService();
  final _votacionService = VotacionService();
  final _categoriaService = CategoriaService();
  final _criterioService = CriterioService();

  late TabController _tabController;

  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _descripcionController = TextEditingController();

  DateTime? _fechaInicio;
  DateTime? _fechaFin;
  DateTime? _fechaInicioVotacion;
  DateTime? _fechaFinVotacion;
  bool _permitirAutovoto = false;
  bool _votacionAnonima = false;
  bool _comentariosObligatorios = false;

  Timer? _debounce;

  Future<List<ParticipanteDTO>>? _futureParticipantes;

  Future<List<dynamic>>? _futureVotaciones;
  bool _mostrarFormularioNuevaVotacion = false;
  final TextEditingController _nuevaVotacionController = TextEditingController();
  bool _nuevaEsPopular = true;
  bool _nuevaEsExperta = false;
  String _nuevaMecanica = 'ESTANDAR';
  bool _nuevaPermiteAutovoto = true;
  bool _nuevaEsAnonima = false;
  bool _nuevaComentariosObligatorios = false;
  final TextEditingController _nuevosPuntosController = TextEditingController();
  List<CriterioFilaData> _nuevosCriteriosMulti = [];
  List<CriterioDTO> _criteriosPredefinidos = [];
  bool _cargandoCriterios = false;

  String? _estadoEvento;
  bool get _esFinalizado => _estadoEvento == 'FINALIZADO' || _estadoEvento == 'TERMINADO';
  bool get _esActivo => _estadoEvento == 'ACTIVO';

  // Animaciones de fondo
  late AnimationController _bgController;
  late Animation<Offset> _orb1Animation;
  late Animation<Offset> _orb2Animation;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    
    _bgController = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat(reverse: true);
    _orb1Animation = Tween<Offset>(begin: const Offset(-0.1, -0.2), end: const Offset(0.2, 0.3)).animate(CurvedAnimation(parent: _bgController, curve: Curves.easeInOutSine));
    _orb2Animation = Tween<Offset>(begin: const Offset(0.2, 0.2), end: const Offset(-0.3, -0.1)).animate(CurvedAnimation(parent: _bgController, curve: Curves.easeInOutSine));

    _cargarDatosEvento();
    _cargarVotaciones();
    _cargarParticipantes();
  }

  Future<void> _cargarDatosEvento() async {
    try {
      final eventos = await _eventoService.obtenerTodos();
      final evento = eventos.firstWhere(
        (e) => e.id == widget.idEvento,
        orElse: () => EventoDTO(id: 0, nombre: 'No encontrado'),
      );
      setState(() {
        _nombreController.text = evento.nombre;
        _descripcionController.text = evento.descripcion ?? '';
        _fechaInicio = evento.fechaInicioVotacion;
        _fechaFin = evento.fechaFinVotacion;
        _estadoEvento = evento.estado ?? 'CREADO';
      });
    } catch (e) {
      debugPrint('Error cargando evento: $e');
    }
  }

  void _cargarVotaciones() {
    setState(() {
      _futureVotaciones = _votacionService.obtenerVotacionesPorEvento(widget.idEvento);
    });
  }

  void _cargarParticipantes() {
    setState(() {
      _futureParticipantes = _eventoService.obtenerParticipantes(widget.idEvento);
    });
  }

  Future<void> _seleccionarFecha(BuildContext context, bool esInicio) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: (esInicio ? _fechaInicio : _fechaFin) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      builder: (context, child) => Theme(data: ThemeData.light().copyWith(colorScheme: const ColorScheme.light(primary: Color(0xFF111827))), child: child!),
    );

    if (pickedDate != null && mounted) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime((esInicio ? _fechaInicio : _fechaFin) ?? DateTime.now()),
        builder: (BuildContext context, Widget? child) {
          return Theme(data: ThemeData.light().copyWith(colorScheme: const ColorScheme.light(primary: Color(0xFF111827))), child: MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!));
        },
      );

      if (pickedTime != null) {
        final dateTimeCompleto = DateTime(pickedDate.year, pickedDate.month, pickedDate.day, pickedTime.hour, pickedTime.minute);
        DateTime? nuevaInicio = esInicio ? dateTimeCompleto : _fechaInicio;
        DateTime? nuevaFin = esInicio ? _fechaFin : dateTimeCompleto;

        if (nuevaInicio != null && nuevaFin != null && nuevaInicio.isAfter(nuevaFin)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La fecha de inicio no puede ser posterior a la fecha de fin'), backgroundColor: Colors.red));
          return;
        }

        setState(() {
          if (esInicio) _fechaInicio = dateTimeCompleto; else _fechaFin = dateTimeCompleto;
        });
        _guardarCambiosGeneral();
      }
    }
  }

  Future<void> _seleccionarFechaVotacion(BuildContext context, bool esInicio) async {
    DateTime firstDate = _fechaInicio ?? DateTime(2000);
    DateTime lastDate = _fechaFin ?? DateTime(2101);
    DateTime initDate = (esInicio ? _fechaInicioVotacion : _fechaFinVotacion) ?? DateTime.now();
    if (initDate.isBefore(firstDate)) initDate = firstDate;
    if (initDate.isAfter(lastDate)) initDate = lastDate;

    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: initDate,
      firstDate: firstDate,
      lastDate: lastDate,
      locale: const Locale('es', 'ES'),
      builder: (context, child) => Theme(data: ThemeData.light().copyWith(colorScheme: const ColorScheme.light(primary: Color(0xFF111827))), child: child!),
    );

    if (pickedDate != null && mounted) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(initDate),
        builder: (BuildContext context, Widget? child) {
          return Theme(data: ThemeData.light().copyWith(colorScheme: const ColorScheme.light(primary: Color(0xFF111827))), child: MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!));
        },
      );

      if (pickedTime != null) {
        final dateTimeCompleto = DateTime(pickedDate.year, pickedDate.month, pickedDate.day, pickedTime.hour, pickedTime.minute);
        DateTime? nuevaInicio = esInicio ? dateTimeCompleto : _fechaInicioVotacion;
        DateTime? nuevaFin = esInicio ? _fechaFinVotacion : dateTimeCompleto;

        if (nuevaInicio != null && nuevaFin != null && nuevaInicio.isAfter(nuevaFin)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La fecha de inicio no puede ser posterior a la fecha de fin'), backgroundColor: Colors.red));
          return;
        }
        if (nuevaInicio != null && _fechaInicio != null && nuevaInicio.isBefore(_fechaInicio!)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La fecha de inicio de la votación no puede ser anterior a la del evento'), backgroundColor: Colors.red));
          return;
        }
        if (nuevaFin != null && _fechaFin != null && nuevaFin.isAfter(_fechaFin!)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La fecha de fin de la votación no puede ser posterior a la del evento'), backgroundColor: Colors.red));
          return;
        }

        setState(() {
          if (esInicio) _fechaInicioVotacion = dateTimeCompleto; else _fechaFinVotacion = dateTimeCompleto;
        });
      }
    }
  }

  Future<void> _editarFechaVotacion(BuildContext context, bool esInicio, dynamic votacion) async {
    DateTime firstDate = _fechaInicio ?? DateTime(2000);
    DateTime lastDate = _fechaFin ?? DateTime(2101);
    DateTime? fechaInicioVotacion = votacion['inicio'] != null ? DateTime.tryParse(votacion['inicio'].toString()) : null;
    DateTime? fechaFinVotacion = votacion['fin'] != null ? DateTime.tryParse(votacion['fin'].toString()) : null;
    DateTime initDate = (esInicio ? fechaInicioVotacion : fechaFinVotacion) ?? DateTime.now();
    if (initDate.isBefore(firstDate)) initDate = firstDate;
    if (initDate.isAfter(lastDate)) initDate = lastDate;

    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: initDate,
      firstDate: firstDate,
      lastDate: lastDate,
      locale: const Locale('es', 'ES'),
      builder: (context, child) => Theme(data: ThemeData.light().copyWith(colorScheme: const ColorScheme.light(primary: Color(0xFF111827))), child: child!),
    );

    if (pickedDate != null && mounted) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(initDate),
        builder: (BuildContext context, Widget? child) {
          return Theme(data: ThemeData.light().copyWith(colorScheme: const ColorScheme.light(primary: Color(0xFF111827))), child: MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!));
        },
      );

      if (pickedTime != null) {
        final dateTimeCompleto = DateTime(pickedDate.year, pickedDate.month, pickedDate.day, pickedTime.hour, pickedTime.minute);
        DateTime? nuevaInicio = esInicio ? dateTimeCompleto : fechaInicioVotacion;
        DateTime? nuevaFin = esInicio ? fechaFinVotacion : dateTimeCompleto;

        if (nuevaInicio != null && nuevaFin != null && nuevaInicio.isAfter(nuevaFin)) {
          if (esInicio) nuevaFin = nuevaInicio.add(const Duration(hours: 1));
          else nuevaInicio = nuevaFin.subtract(const Duration(hours: 1));
        }
        if (nuevaInicio != null && _fechaInicio != null && nuevaInicio.isBefore(_fechaInicio!)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La fecha de inicio de la votación no puede ser anterior a la del evento'), backgroundColor: Colors.red));
          return;
        }
        if (nuevaFin != null && _fechaFin != null && nuevaFin.isAfter(_fechaFin!)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La fecha de fin de la votación no puede ser posterior a la del evento'), backgroundColor: Colors.red));
          return;
        }

        setState(() {
          votacion['inicio'] = nuevaInicio?.toIso8601String();
          votacion['fin'] = nuevaFin?.toIso8601String();
        });
        await _guardarCambiosVotacion(votacion);
        _cargarVotaciones();
      }
    }
  }

  void _onTextoCambiado(String _) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 1000), () {
      _guardarCambiosGeneral();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nombreController.dispose();
    _descripcionController.dispose();
    _nuevaVotacionController.dispose();
    _nuevosPuntosController.dispose();
    for (var f in _nuevosCriteriosMulti) {
      f.dispose();
    }
    _debounce?.cancel();
    _bgController.dispose();
    super.dispose();
  }

  void cargarFechasVotacionNueva() {
    _fechaInicioVotacion = _fechaInicioVotacion ?? _fechaInicio;
    _fechaFinVotacion = _fechaFinVotacion ?? _fechaFin;
  }

  Future<void> _cargarCriteriosPredefinados() async {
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

  double _totalPesoNuevo() {
    return _nuevosCriteriosMulti.fold(0.0, (sum, f) => sum + (double.tryParse(f.pesoController.text) ?? 0.0));
  }

  // ─── Shared UI helpers ───────────────────────────────────────────────────

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildDateChip({
    required DateTime? date,
    required String placeholder,
    required VoidCallback? onTap,
  }) {
    final bool hasDate = date != null;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: hasDate ? const Color(0xFF111827).withOpacity(0.05) : Colors.white.withOpacity(0.7),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasDate ? const Color(0xFF111827) : Colors.white,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.calendar_today_rounded, size: 14,
                color: (onTap == null) ? const Color(0xFFD1D5DB) : (hasDate ? const Color(0xFF111827) : const Color(0xFF9CA3AF))),
            const SizedBox(width: 8),
            Text(
              hasDate ? _formatDate(date) : placeholder,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: (onTap == null) ? const Color(0xFFD1D5DB) : (hasDate ? const Color(0xFF111827) : const Color(0xFF6B7280)),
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
    required Function(bool)? onChanged,
  }) {
    final bool disabled = onChanged == null;
    return GestureDetector(
      onTap: disabled ? null : () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: disabled ? const Color(0xFFF3F4F6) : (value ? bgColor : Colors.white.withOpacity(0.7)),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: disabled ? const Color(0xFFE5E7EB) : (value ? color : Colors.white),
            width: 1.5,
          ),
          boxShadow: value && !disabled ? [BoxShadow(color: color.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 2))] : [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: disabled ? const Color(0xFFD1D5DB) : (value ? color : const Color(0xFF9CA3AF))),
            const SizedBox(width: 6),
            Text(label, style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: disabled ? const Color(0xFFD1D5DB) : (value ? color : const Color(0xFF6B7280)),
            )),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Text(text, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF374151)));
  }

  Widget _buildBadgeEstado(String? estado) {
    Color bgColor;
    Color textColor;

    switch (estado) {
      case 'ACTIVA':
        bgColor = const Color(0xFFECFDF5); textColor = const Color(0xFF059669); break;
      case 'PAUSADA':
        bgColor = const Color(0xFFFFFBEB); textColor = const Color(0xFFD97706); break;
      case 'PROGRAMADA':
      case 'CREADA':
        bgColor = const Color(0xFFF0FDFA); textColor = const Color(0xFF0F766E); break;
      case 'FINALIZADA':
      case 'TERMINADA':
        bgColor = const Color(0xFFFEF2F2); textColor = const Color(0xFFEF4444); break;
      default:
        bgColor = const Color(0xFFF3F4F6); textColor = const Color(0xFF6B7280);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(100)),
      child: Text(estado ?? 'CREADA', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: textColor)),
    );
  }

  // ─── Componentes Visuales Glassmorphism ────────────────────────────────────

  Widget _buildDynamicBackground() {
    return AnimatedBuilder(
      animation: _bgController,
      builder: (context, child) {
        return Stack(
          children: [
            Positioned(
              top: -100 + (_orb1Animation.value.dy * 100), left: -100 + (_orb1Animation.value.dx * 100),
              child: Container(width: 600, height: 600, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF2DD4BF).withOpacity(0.15))),
            ),
            Positioned(
              bottom: -100 + (_orb2Animation.value.dy * 100), right: -50 + (_orb2Animation.value.dx * 100),
              child: Container(width: 500, height: 500, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFEC4899).withOpacity(0.12))),
            ),
            BackdropFilter(filter: ImageFilter.blur(sigmaX: 90, sigmaY: 90), child: Container(color: Colors.transparent)),
          ],
        );
      },
    );
  }

  Widget _buildGlassCard({required Widget child, EdgeInsetsGeometry? padding}) {
    return Container(
      padding: padding ?? const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.65),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.9), width: 1.5),
        boxShadow: [BoxShadow(color: const Color(0xFF2DD4BF).withOpacity(0.04), blurRadius: 30, offset: const Offset(0, 8))],
      ),
      child: child,
    );
  }

  InputDecoration _inputDecGlass(String label, {IconData? icon}) {
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.inter(color: const Color(0xFF6B7280)),
      prefixIcon: icon != null ? Icon(icon, size: 18, color: const Color(0xFF9CA3AF)) : null,
      filled: true,
      fillColor: Colors.white.withOpacity(0.7),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.white.withOpacity(0.8), width: 1.5)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF2DD4BF), width: 1.5)),
    );
  }

  // ─── Scaffold ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4FA),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.5),
                border: const Border(bottom: BorderSide(color: Colors.white, width: 1.5)),
              ),
            ),
          ),
        ),
        leadingWidth: 80,
        leading: Padding(
          padding: const EdgeInsets.only(left: 24.0, top: 8, bottom: 8),
          child: InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.8),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [BoxShadow(color: const Color(0xFF2DD4BF).withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))]
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Color(0xFF111827)),
            ),
          ),
        ),
        title: Text(
          _nombreController.text.isEmpty ? 'Configuración del Evento' : _nombreController.text,
          style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800, color: const Color(0xFF111827)),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.5),
              borderRadius: BorderRadius.circular(16),
            ),
            child: TabBar(
              controller: _tabController,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                color: const Color(0xFF111827),
                borderRadius: BorderRadius.circular(16),
              ),
              labelColor: Colors.white,
              unselectedLabelColor: const Color(0xFF6B7280),
              labelStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
              unselectedLabelStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500),
              dividerColor: Colors.transparent,
              tabs: const [
                Tab(text: 'General'),
                Tab(text: 'Votaciones'),
                Tab(text: 'Usuarios'),
              ],
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          _buildDynamicBackground(),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800), // Ancho máximo para Web
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildTabGeneral(),
                    _buildTabVotaciones(),
                    _buildTabUsuarios(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Tab: General ─────────────────────────────────────────────────────────

  Widget _buildTabGeneral() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Status banner
          if (_estadoEvento != null)
            Container(
              margin: const EdgeInsets.only(bottom: 24),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: _esFinalizado ? const Color(0xFFFEF2F2).withOpacity(0.8) : (_esActivo ? const Color(0xFFECFDF5).withOpacity(0.8) : Colors.white.withOpacity(0.7)),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _esFinalizado ? const Color(0xFFFECACA) : (_esActivo ? const Color(0xFFA7F3D0) : Colors.white), width: 1.5),
              ),
              child: Row(
                children: [
                  Icon(
                    _esFinalizado ? Icons.lock_rounded : (_esActivo ? Icons.radio_button_checked_rounded : Icons.schedule_rounded),
                    size: 20,
                    color: _esFinalizado ? const Color(0xFFEF4444) : (_esActivo ? const Color(0xFF059669) : const Color(0xFF0F766E)),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    _esFinalizado ? 'Este evento está finalizado. Solo lectura.' : (_esActivo ? 'Evento activo · Fechas de inicio bloqueadas' : 'Evento en estado: ${_estadoEvento ?? 'CREADO'}'),
                    style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: _esFinalizado ? const Color(0xFFEF4444) : (_esActivo ? const Color(0xFF059669) : const Color(0xFF0F766E))),
                  ),
                ],
              ),
            ),

          // Main form card
          _buildGlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: const Color(0xFF111827).withOpacity(0.05), borderRadius: BorderRadius.circular(12)),
                          child: const Icon(Icons.edit_note_rounded, color: Color(0xFF111827), size: 20),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Datos del Evento', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800, color: const Color(0xFF111827))),
                            Text('Autoguardado al escribir', style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF6B7280))),
                          ],
                        ),
                      ],
                    ),
                    _buildBadgeEstado(_estadoEvento ?? 'CREADO'),
                  ],
                ),
                const SizedBox(height: 32),

                _sectionLabel('Nombre del evento'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nombreController,
                  enabled: !_esFinalizado,
                  onChanged: _onTextoCambiado,
                  style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF111827)),
                  decoration: _inputDecGlass('Nombre del Evento', icon: Icons.event_outlined),
                ),
                const SizedBox(height: 24),

                _sectionLabel('Descripción'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _descripcionController,
                  enabled: !_esFinalizado,
                  onChanged: _onTextoCambiado,
                  maxLines: 4,
                  style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF111827)),
                  decoration: _inputDecGlass('Describe el propósito del evento...').copyWith(alignLabelWithHint: true),
                ),
                const SizedBox(height: 32),

                Container(height: 1, color: Colors.white),
                const SizedBox(height: 24),

                _sectionLabel('Período del evento'),
                const SizedBox(height: 4),
                Text('Las fechas delimitan cuándo se puede votar en las categorías.', style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF9CA3AF))),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _buildDateChip(
                      date: _fechaInicio,
                      placeholder: 'Fecha inicio',
                      onTap: (_esFinalizado || _esActivo) ? null : () => _seleccionarFecha(context, true),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Icon(Icons.arrow_forward_rounded, size: 16, color: Color(0xFF9CA3AF)),
                    ),
                    _buildDateChip(
                      date: _fechaFin,
                      placeholder: 'Fecha fin',
                      onTap: _esFinalizado ? null : () => _seleccionarFecha(context, false),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (!_esFinalizado) ...[
            const SizedBox(height: 24),
            _buildGlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: const Color(0xFFEF4444).withOpacity(0.10), borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444), size: 20),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Zona de peligro', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: const Color(0xFF111827))),
                        Text('Esta acción es permanente e irreversible.', style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF6B7280))),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  OutlinedButton(
                    onPressed: () => _confirmarEliminacionEvento(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFEF4444),
                      side: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                    child: Text('Eliminar Evento', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─── Tab: Votaciones ──────────────────────────────────────────────────────

  Widget _buildTabVotaciones() {
    cargarFechasVotacionNueva();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Votaciones del Evento', style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w800, color: const Color(0xFF111827))),
              if (!_esFinalizado)
                ElevatedButton.icon(
                  onPressed: () => setState(() => _mostrarFormularioNuevaVotacion = !_mostrarFormularioNuevaVotacion),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _mostrarFormularioNuevaVotacion ? Colors.white : const Color(0xFF111827),
                    foregroundColor: _mostrarFormularioNuevaVotacion ? const Color(0xFF111827) : Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    elevation: _mostrarFormularioNuevaVotacion ? 0 : 2,
                  ),
                  icon: Icon(_mostrarFormularioNuevaVotacion ? Icons.close_rounded : Icons.add_rounded, size: 18),
                  label: Text(_mostrarFormularioNuevaVotacion ? 'Cancelar' : 'Añadir Votación', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                ),
            ],
          ),
          const SizedBox(height: 24),

          // Formulario Nueva Votación
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 300),
            crossFadeState: _mostrarFormularioNuevaVotacion ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: _buildGlassCard(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: const Color(0xFF2DD4BF).withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.ballot_outlined, color: Color(0xFF0F766E), size: 20),
                      ),
                      const SizedBox(width: 12),
                      Text('Nueva categoría de votación', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: const Color(0xFF111827))),
                    ],
                  ),
                  const SizedBox(height: 24),

                  _sectionLabel('Nombre'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nuevaVotacionController,
                    style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF111827)),
                    decoration: _inputDecGlass('Ej. Mejor Diseño UI', icon: Icons.label_outline_rounded),
                  ),
                  const SizedBox(height: 20),

                  _sectionLabel('Mecánica de votación'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _nuevaMecanica,
                          decoration: _inputDecGlass('Mecánica', icon: Icons.tune_rounded),
                          items: const [
                            DropdownMenuItem(value: 'ESTANDAR', child: Text('Estándar (1-10)', style: TextStyle(fontSize: 14))),
                            DropdownMenuItem(value: 'REPARTO', child: Text('Reparto de Puntos', style: TextStyle(fontSize: 14))),
                            DropdownMenuItem(value: 'RANKING', child: Text('Ranking (Top 3)', style: TextStyle(fontSize: 14))),
                            DropdownMenuItem(value: 'MULTICRITERIO', child: Text('Multicriterio', style: TextStyle(fontSize: 14))),
                          ],
                          onChanged: (val) {
                            setState(() => _nuevaMecanica = val!);
                            if (val == 'MULTICRITERIO') _cargarCriteriosPredefinados();
                          },
                        ),
                      ),
                      if (_nuevaMecanica == 'REPARTO') ...[
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 130,
                          child: TextFormField(
                            controller: _nuevosPuntosController,
                            keyboardType: TextInputType.number,
                            style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF111827)),
                            decoration: _inputDecGlass('Puntos Máx'),
                          ),
                        ),
                      ],
                    ],
                  ),

                  if (_nuevaMecanica == 'MULTICRITERIO') _buildPanelMulticriterioNuevo(),

                  const SizedBox(height: 24),
                  _sectionLabel('Tipos de voto permitidos'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12, runSpacing: 12,
                    children: [
                      _buildVoteToggle(
                        value: _nuevaEsPopular, label: 'Público General', icon: Icons.people_rounded,
                        color: const Color(0xFF0EA5E9), bgColor: const Color(0xFFEFF6FF),
                        onChanged: (v) => setState(() => _nuevaEsPopular = v),
                      ),
                      _buildVoteToggle(
                        value: _nuevaEsExperta, label: 'Jurado Experto', icon: Icons.gavel_rounded,
                        color: const Color(0xFFD97706), bgColor: const Color(0xFFFFFBEB),
                        onChanged: (v) => setState(() => _nuevaEsExperta = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  _sectionLabel('Período de votación'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12, runSpacing: 12,
                    children: [
                      _buildDateChip(date: _fechaInicioVotacion, placeholder: 'Inicio', onTap: _esFinalizado ? null : () => _seleccionarFechaVotacion(context, true)),
                      const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Icon(Icons.arrow_forward_rounded, size: 16, color: Color(0xFF9CA3AF))),
                      _buildDateChip(date: _fechaFinVotacion, placeholder: 'Fin', onTap: _esFinalizado ? null : () => _seleccionarFechaVotacion(context, false)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  _sectionLabel('Reglas específicas'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12, runSpacing: 12,
                    children: [
                      _buildVoteToggle(
                        value: _nuevaPermiteAutovoto, label: 'Permitir AutoVoto', icon: Icons.how_to_vote_rounded,
                        color: const Color(0xFF2DD4BF), bgColor: const Color(0xFFF0FDFA),
                        onChanged: (v) => setState(() => _nuevaPermiteAutovoto = v),
                      ),
                      _buildVoteToggle(
                        value: _nuevaEsAnonima, label: 'Votación Anónima', icon: Icons.visibility_off_rounded,
                        color: const Color(0xFF8B5CF6), bgColor: const Color(0xFFF5F3FF),
                        onChanged: (v) => setState(() => _nuevaEsAnonima = v),
                      ),
                      _buildVoteToggle(
                        value: _nuevaComentariosObligatorios, label: 'Comentarios Oblig.', icon: Icons.comment_rounded,
                        color: const Color(0xFFEC4899), bgColor: const Color(0xFFFDF2F8),
                        onChanged: (v) => setState(() => _nuevaComentariosObligatorios = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        if (_nuevaVotacionController.text.isNotEmpty) {
                          try {
                            int? puntos = _nuevaMecanica == 'REPARTO' ? int.tryParse(_nuevosPuntosController.text) : null;
                            if (_nuevaMecanica == 'REPARTO' && (puntos == null || puntos <= 0)) {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Debe indicar los puntos a repartir'))); return;
                            }
                            if (_nuevaMecanica == 'MULTICRITERIO') {
                              if (_nuevosCriteriosMulti.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Añade al menos un criterio'))); return;
                              }
                              final total = _totalPesoNuevo();
                              if ((total - 100.0).abs() > 0.01) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Los pesos deben sumar 100% (actual: ${total.toStringAsFixed(0)}%)'))); return;
                              }
                            }

                            final idVotacion = await _votacionService.crearVotacion(
                              widget.idEvento, _nuevaVotacionController.text, _fechaInicioVotacion ?? DateTime.now(), _fechaFinVotacion ?? DateTime.now(),
                              _nuevaEsPopular, _nuevaEsExperta, _nuevaMecanica, puntos,
                            );

                            if (_nuevaMecanica == 'MULTICRITERIO' && _nuevosCriteriosMulti.isNotEmpty) {
                              final criterios = _nuevosCriteriosMulti.map((f) {
                                final peso = double.tryParse(f.pesoController.text) ?? 0;
                                if (f.esPersonalizado) {
                                  return {'nombre': f.nombreController.text.trim(), 'valorMin': double.tryParse(f.valorMinController.text) ?? 0, 'valorMax': double.tryParse(f.valorMaxController.text) ?? 10, 'peso': peso};
                                } else {
                                  return {'idCriterio': f.idCriterio, 'peso': peso};
                                }
                              }).toList();
                              await _votacionService.asignarCriterios(idVotacion, criterios);
                            }

                            if (!_nuevaPermiteAutovoto) {
                              try { await _votacionService.actualizarAutovoto(idVotacion, false); } catch (_) {}
                            }

                            _nuevaVotacionController.clear();
                            setState(() {
                              _nuevaEsPopular = true; _nuevaEsExperta = false; _nuevaMecanica = 'ESTANDAR';
                              _nuevaPermiteAutovoto = true; _nuevaEsAnonima = false; _nuevaComentariosObligatorios = false;
                              _nuevosPuntosController.clear();
                              for (var f in _nuevosCriteriosMulti) { f.dispose(); }
                              _nuevosCriteriosMulti = []; _mostrarFormularioNuevaVotacion = false;
                            });
                            _cargarVotaciones();
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF111827), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Guardar Categoría', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Lista de Votaciones Existentes
          FutureBuilder<List<dynamic>>(
            future: _futureVotaciones,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Color(0xFF2DD4BF)));
              if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}', style: GoogleFonts.inter(color: const Color(0xFF6B7280))));
              final votaciones = snapshot.data ?? [];
              if (votaciones.isEmpty) {
                return Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 40),
                    padding: const EdgeInsets.all(40),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.6), borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.white)),
                    child: Column(
                      children: [
                        const Icon(Icons.ballot_outlined, size: 48, color: Color(0xFF9CA3AF)),
                        const SizedBox(height: 16),
                        Text('No hay categorías creadas', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: const Color(0xFF111827))),
                        Text('Usa el botón superior para añadir una.', style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF6B7280))),
                      ],
                    ),
                  ),
                );
              }
              // Grid para web (MaxCrossAxisExtent)
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 350,
                  mainAxisSpacing: 24,
                  crossAxisSpacing: 24,
                  childAspectRatio: 0.90, // Más espacio vertical
                ),
                itemCount: votaciones.length,
                itemBuilder: (context, index) => _buildVotacionCard(votaciones[index]),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildVotacionCard(dynamic votacion) {
    final nombre = votacion['nombre'] ?? votacion['tipo'] ?? 'Sin nombre';
    final mecanica = votacion['tipoMecanica'] ?? votacion['tipo_mecanica'] ?? 'ESTANDAR';
    final esPopular = votacion['votacionPopular'] == true;
    final esExperta = votacion['votacionExperta'] == true;
    final estado = votacion['estado'] ?? 'CREADA';
    
    return GestureDetector(
      onTap: () => _mostrarOpcionesVotacion(context, votacion),
      child: _buildGlassCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(nombre, style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800, color: const Color(0xFF111827)), maxLines: 2, overflow: TextOverflow.ellipsis),
                    ),
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE5E7EB))),
                      child: const Icon(Icons.settings_rounded, size: 16, color: Color(0xFF6B7280)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFF111827), borderRadius: BorderRadius.circular(8)),
                  child: Text(mecanica, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6, runSpacing: 6,
                  children: [
                    if (esPopular) Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(100), border: Border.all(color: const Color(0xFF7DD3FC))), child: Text('Público', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF0EA5E9)))),
                    if (esExperta) Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: const Color(0xFFFFFBEB), borderRadius: BorderRadius.circular(100), border: Border.all(color: const Color(0xFFFCD34D))), child: Text('Jurado', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFFD97706)))),
                  ],
                ),
                const SizedBox(height: 12),
                _buildBadgeEstado(estado),
              ],
            ),
            GestureDetector(
              onTap: () => _mostrarDialogoPremios(context, votacion),
              child: Container(
                margin: const EdgeInsets.only(top: 16),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: const Color(0xFFD97706).withOpacity(0.12), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFD97706).withOpacity(0.3))),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.emoji_events_rounded, color: Color(0xFFD97706), size: 16),
                    const SizedBox(width: 8),
                    Text('Gestionar Premios', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFFD97706))),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Panel Multicriterio Nuevo (Restilizado para coincidir)
  Widget _buildPanelMulticriterioNuevo() {
    final totalPeso = _totalPesoNuevo();
    final pesoValido = (totalPeso - 100.0).abs() < 0.01;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Criterios de Evaluación', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: const Color(0xFF374151))),
            ElevatedButton.icon(
              onPressed: _cargandoCriterios ? null : () => setState(() => _nuevosCriteriosMulti.add(CriterioFilaData())),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF111827).withOpacity(0.05), foregroundColor: const Color(0xFF111827), elevation: 0, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Añadir'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...List.generate(_nuevosCriteriosMulti.length, (i) {
          final fila = _nuevosCriteriosMulti[i];
          final List<DropdownMenuItem<String>> items = [
            ..._criteriosPredefinidos.map((c) => DropdownMenuItem<String>(value: c.id.toString(), child: Text(c.nombre, style: const TextStyle(fontSize: 13)))),
            const DropdownMenuItem<String>(value: '__nuevo__', child: Text('+ Crear nuevo criterio', style: TextStyle(fontSize: 13, color: Color(0xFF2DD4BF), fontWeight: FontWeight.w600))),
          ];
          final String? dropdownValue = fila.esPersonalizado ? '__nuevo__' : (fila.idCriterio != null ? fila.idCriterio.toString() : null);

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.7), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white)),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<String>(
                        value: dropdownValue,
                        decoration: _inputDecGlass('Seleccionar Criterio'),
                        items: items,
                        onChanged: (val) => setState(() {
                          if (val == '__nuevo__') { fila.esPersonalizado = true; fila.idCriterio = null; }
                          else { fila.esPersonalizado = false; fila.idCriterio = int.tryParse(val ?? ''); }
                        }),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 90,
                      child: TextFormField(
                        controller: fila.pesoController,
                        keyboardType: TextInputType.number,
                        decoration: _inputDecGlass('Peso %'),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => setState(() { fila.dispose(); _nuevosCriteriosMulti.removeAt(i); }),
                      icon: const Icon(Icons.remove_circle_outline_rounded, color: Color(0xFFEF4444)),
                      tooltip: 'Eliminar Criterio',
                    ),
                  ],
                ),
                if (fila.esPersonalizado) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(flex: 3, child: TextFormField(controller: fila.nombreController, decoration: _inputDecGlass('Nombre del criterio'))),
                      const SizedBox(width: 12),
                      SizedBox(width: 70, child: TextFormField(controller: fila.valorMinController, keyboardType: TextInputType.number, decoration: _inputDecGlass('Mín'))),
                      const SizedBox(width: 12),
                      SizedBox(width: 70, child: TextFormField(controller: fila.valorMaxController, keyboardType: TextInputType.number, decoration: _inputDecGlass('Máx'))),
                    ],
                  ),
                ],
              ],
            ),
          );
        }),
        const SizedBox(height: 8),
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: pesoValido ? const Color(0xFFECFDF5).withOpacity(0.8) : const Color(0xFFFEF2F2).withOpacity(0.8),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: pesoValido ? const Color(0xFF059669) : const Color(0xFFEF4444)),
          ),
          child: Row(
            children: [
              Icon(pesoValido ? Icons.check_circle_rounded : Icons.error_rounded, size: 18, color: pesoValido ? const Color(0xFF059669) : const Color(0xFFEF4444)),
              const SizedBox(width: 10),
              Text(
                'Suma de Pesos: ${totalPeso.toStringAsFixed(0)}% / 100%${pesoValido ? '' : '  (debe ser exactamente 100%)'}',
                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: pesoValido ? const Color(0xFF059669) : const Color(0xFFEF4444)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Ajuste del modal de opciones de votación para web (Centrado en pantalla con constraints)
  void _mostrarOpcionesVotacion(BuildContext context, dynamic votacion) {
    showDialog(
      context: context,
      builder: (ctx) {
        final TextEditingController nombreCtrl = TextEditingController(text: votacion['nombre'] ?? votacion['tipo'] ?? '');
        bool esPopular = votacion['votacionPopular'] == true;
        bool esExperta = votacion['votacionExperta'] == true;
        bool localAutoVoto = votacion['permiteAutovoto'] ?? _permitirAutovoto;
        bool localAnonima = votacion['anonima'] ?? votacion['esAnonima'] ?? _votacionAnonima;
        bool localComentarios = votacion['comentariosObligatorios'] ?? _comentariosObligatorios;

        return StatefulBuilder(
          builder: (modalContext, setStateDialog) {
            final inicioD = votacion['inicio'] != null ? DateTime.tryParse(votacion['inicio'].toString()) : null;
            final finD = votacion['fin'] != null ? DateTime.tryParse(votacion['fin'].toString()) : null;
            final String estadoVotacion = votacion['estado'] ?? 'CREADA';
            final bool isFinalizada = estadoVotacion == 'FINALIZADA' || estadoVotacion == 'TERMINADA';
            final bool isActivaOPausada = estadoVotacion == 'ACTIVA' || estadoVotacion == 'PAUSADA';
            final bool isCreada = estadoVotacion == 'CREADA' || estadoVotacion == 'PROGRAMADA';

            return Dialog(
              backgroundColor: Colors.transparent,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600, maxHeight: 800),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      padding: const EdgeInsets.all(32),
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFF2DD4BF).withOpacity(0.15), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.settings_suggest_rounded, color: Color(0xFF0F766E), size: 20)),
                                    const SizedBox(width: 16),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Opciones de Votación', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800, color: const Color(0xFF111827))),
                                        _buildBadgeEstado(estadoVotacion),
                                      ],
                                    ),
                                  ],
                                ),
                                IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close_rounded)),
                              ],
                            ),
                            const SizedBox(height: 32),

                            if (!_esFinalizado && isCreada) ...[
                              Focus(
                                onFocusChange: (hasFocus) async {
                                  if (!hasFocus && votacion['nombre'] != nombreCtrl.text.trim()) {
                                    votacion['nombre'] = nombreCtrl.text.trim();
                                    await _guardarCambiosVotacion(votacion);
                                    _cargarVotaciones();
                                  }
                                },
                                child: TextFormField(
                                  controller: nombreCtrl,
                                  decoration: _inputDecGlass('Nombre de la votación', icon: Icons.label_outline_rounded),
                                ),
                              ),
                              const SizedBox(height: 24),
                              Text('Tipos de voto', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF374151))),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 12, runSpacing: 12,
                                children: [
                                  _buildVoteToggle(value: esPopular, label: 'Público', icon: Icons.people_rounded, color: const Color(0xFF0EA5E9), bgColor: const Color(0xFFEFF6FF), onChanged: (v) async { setStateDialog(() => esPopular = v); votacion['votacionPopular'] = v; await _guardarCambiosVotacion(votacion); _cargarVotaciones(); }),
                                  _buildVoteToggle(value: esExperta, label: 'Jurado', icon: Icons.gavel_rounded, color: const Color(0xFFD97706), bgColor: const Color(0xFFFFFBEB), onChanged: (v) async { setStateDialog(() => esExperta = v); votacion['votacionExperta'] = v; await _guardarCambiosVotacion(votacion); _cargarVotaciones(); }),
                                ],
                              ),
                              const SizedBox(height: 24),
                              Container(height: 1, color: Colors.white),
                              const SizedBox(height: 24),
                              Text('Reglas', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF374151))),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 12, runSpacing: 12,
                                children: [
                                  _buildVoteToggle(value: localAutoVoto, label: 'AutoVoto', icon: Icons.how_to_vote_rounded, color: const Color(0xFF2DD4BF), bgColor: const Color(0xFFF0FDFA), onChanged: (v) async { setStateDialog(() => localAutoVoto = v); votacion['permiteAutovoto'] = v; try { await _votacionService.actualizarAutovoto(votacion['id'], v); } catch (_) {} }),
                                  _buildVoteToggle(value: localAnonima, label: 'Anónima', icon: Icons.visibility_off_rounded, color: const Color(0xFF8B5CF6), bgColor: const Color(0xFFF5F3FF), onChanged: (v) { setStateDialog(() => localAnonima = v); votacion['anonima'] = v; _guardarCambiosVotacion(votacion); }),
                                  _buildVoteToggle(value: localComentarios, label: 'Comentarios', icon: Icons.comment_rounded, color: const Color(0xFFEC4899), bgColor: const Color(0xFFFDF2F8), onChanged: (v) { setStateDialog(() => localComentarios = v); votacion['comentariosObligatorios'] = v; _guardarCambiosVotacion(votacion); }),
                                ],
                              ),
                              const SizedBox(height: 24),
                              Container(height: 1, color: Colors.white),
                              const SizedBox(height: 24),
                            ] else ...[
                              Text(votacion['nombre'] ?? votacion['tipo'] ?? 'Sin nombre', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700, color: const Color(0xFF111827))),
                              const SizedBox(height: 24),
                            ],

                            // Actions
                            _buildSheetActionTile(
                              icon: Icons.calendar_month_rounded, color: const Color(0xFF059669), title: 'Modificar fecha de inicio', subtitle: inicioD == null ? 'Sin definir' : _formatDate(inicioD), enabled: !_esFinalizado && isCreada,
                              onTap: () async { Navigator.pop(ctx); await _editarFechaVotacion(context, true, votacion); },
                            ),
                            const SizedBox(height: 12),
                            _buildSheetActionTile(
                              icon: Icons.event_busy_rounded, color: const Color(0xFFEF4444), title: 'Modificar fecha de fin', subtitle: finD == null ? 'Sin definir' : _formatDate(finD), enabled: !_esFinalizado && (isCreada || isActivaOPausada),
                              onTap: () async { Navigator.pop(ctx); await _editarFechaVotacion(context, false, votacion); },
                            ),

                            if (!_esFinalizado && isCreada) ...[
                              const SizedBox(height: 12),
                              _buildSheetActionTile(icon: Icons.delete_outline_rounded, color: const Color(0xFFEF4444), title: 'Eliminar votación', enabled: true, onTap: () { Navigator.pop(ctx); _confirmarEliminacionVotacion(context, votacion['id']); }),
                            ],
                            if (estadoVotacion == 'ACTIVA') ...[
                              const SizedBox(height: 12),
                              _buildSheetActionTile(icon: Icons.pause_circle_outline_rounded, color: const Color(0xFFD97706), title: 'Pausar votación', enabled: true, onTap: () async { Navigator.pop(ctx); try { await _votacionService.pausarVotacion(votacion['id']); _cargarVotaciones(); if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Votación pausada'))); } catch (e) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'))); } }),
                            ],
                            if (estadoVotacion == 'PAUSADA') ...[
                              const SizedBox(height: 12),
                              _buildSheetActionTile(icon: Icons.play_circle_outline_rounded, color: const Color(0xFF059669), title: 'Reanudar votación', enabled: true, onTap: () async { Navigator.pop(ctx); try { await _votacionService.reanudarVotacion(votacion['id']); _cargarVotaciones(); if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Votación reanudada'))); } catch (e) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'))); } }),
                            ],
                            if (isActivaOPausada) ...[
                              const SizedBox(height: 12),
                              _buildSheetActionTile(icon: Icons.stop_rounded, color: const Color(0xFFEF4444), title: 'Finalizar votación', enabled: true, onTap: () { Navigator.pop(ctx); _confirmarFinalizacionVotacion(context, votacion); }),
                            ],
                            if (isFinalizada) ...[
                              const SizedBox(height: 24),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.3))),
                                child: Row(
                                  children: [
                                    const Icon(Icons.lock_rounded, size: 18, color: Color(0xFFEF4444)),
                                    const SizedBox(width: 12),
                                    Expanded(child: Text('Esta votación está finalizada y no puede modificarse.', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: const Color(0xFFEF4444)))),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSheetActionTile({required IconData icon, required Color color, required String title, String? subtitle, required bool enabled, required VoidCallback onTap}) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: enabled ? Colors.white.withOpacity(0.6) : const Color(0xFFF3F4F6).withOpacity(0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: enabled ? Colors.white : Colors.transparent, width: 1.5),
          boxShadow: enabled ? [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))] : [],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: enabled ? color.withOpacity(0.15) : const Color(0xFFE5E7EB), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, size: 18, color: enabled ? color : const Color(0xFF9CA3AF)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: enabled ? (color == const Color(0xFFEF4444) ? const Color(0xFFEF4444) : const Color(0xFF111827)) : const Color(0xFF9CA3AF))),
                  if (subtitle != null) Text(subtitle, style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF6B7280))),
                ],
              ),
            ),
            if (enabled) Icon(Icons.chevron_right_rounded, size: 18, color: const Color(0xFF9CA3AF)),
          ],
        ),
      ),
    );
  }

  // ─── Tab: Usuarios ────────────────────────────────────────────────────────

  Widget _buildTabUsuarios() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Participantes', style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w800, color: const Color(0xFF111827))),
              if (!_esFinalizado)
                ElevatedButton.icon(
                  onPressed: () => _mostrarModalAsignar(context),
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF111827), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14)),
                  icon: const Icon(Icons.person_add_rounded, size: 18),
                  label: Text('Asignar Usuarios', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                ),
            ],
          ),
          const SizedBox(height: 24),
          
          FutureBuilder<List<ParticipanteDTO>>(
            future: _futureParticipantes,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(color: Color(0xFF2DD4BF))));
              if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));

              final participantes = snapshot.data ?? [];
              if (participantes.isEmpty) {
                return _buildGlassCard(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.people_outline_rounded, size: 48, color: Color(0xFF9CA3AF)),
                        const SizedBox(height: 16),
                        Text('Sin participantes asignados', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: const Color(0xFF111827))),
                      ],
                    ),
                  ),
                );
              }

              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: participantes.length,
                itemBuilder: (context, index) {
                  final p = participantes[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.7), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white, width: 1.5), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))]),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: const Color(0xFF111827).withOpacity(0.05),
                          child: Text(p.nombreUsuario.isNotEmpty ? p.nombreUsuario[0].toUpperCase() : '?', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800, color: const Color(0xFF111827))),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.nombreUsuario, style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700, color: const Color(0xFF111827))),
                              Text(p.emailUsuario, style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF6B7280))),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE5E7EB))),
                          child: DropdownButton<String>(
                            underline: const SizedBox(),
                            isDense: true,
                            value: ['ORGANIZADOR', 'JURADO', 'PARTICIPANTE', 'PUBLICO'].contains(p.rol) ? p.rol : 'PUBLICO',
                            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFF374151)),
                            items: const [
                              DropdownMenuItem(value: 'ORGANIZADOR', child: Text('Organizador')),
                              DropdownMenuItem(value: 'JURADO', child: Text('Jurado')),
                              DropdownMenuItem(value: 'PARTICIPANTE', child: Text('Participante')),
                              DropdownMenuItem(value: 'PUBLICO', child: Text('Público')),
                            ],
                            onChanged: _esFinalizado ? null : (String? nuevoRol) async {
                              if (nuevoRol != null && nuevoRol != p.rol) {
                                try {
                                  await _eventoService.actualizarRolParticipante(p.id, nuevoRol);
                                  if (mounted) {
                                    setState(() { _futureParticipantes = _eventoService.obtenerParticipantes(widget.idEvento); });
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Rol actualizado'), backgroundColor: Color(0xFF10B981)));
                                  }
                                } catch (e) {
                                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: const Color(0xFFEF4444)));
                                }
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        IconButton(
                          onPressed: _esFinalizado ? null : () => _confirmarEliminacionParticipante(context, p.id, p.nombreUsuario),
                          icon: const Icon(Icons.person_remove_rounded, color: Color(0xFFEF4444)),
                          tooltip: 'Eliminar participante',
                          style: IconButton.styleFrom(backgroundColor: const Color(0xFFFEF2F2)),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  // ─── Dialogs y Logica ───────────────────────────────────────────────────

  void _guardarReglas() {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reglas actualizadas'), duration: Duration(seconds: 1)));
  }

  Future<void> _guardarCambiosGeneral() async {
    if (_esFinalizado) return;
    if (_fechaInicio != null && _fechaFin != null && _fechaInicio!.isAfter(_fechaFin!)) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La fecha de inicio no puede ser posterior a la fecha de fin'), backgroundColor: Colors.red));
      return;
    }
    try {
      await _eventoService.editarEvento(widget.idEvento, _nombreController.text, _descripcionController.text, null, _fechaInicio, _fechaFin);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Guardado automáticamente'), duration: Duration(seconds: 1)));
    } catch (e) {
      debugPrint('Error al guardar: $e');
    }
  }

  Future<void> _guardarCambiosVotacion(dynamic votacion) async {
    if (_esFinalizado) return;
    try {
      DateTime? fechaInicioVotacion = votacion['inicio'] != null ? DateTime.tryParse(votacion['inicio'].toString()) : null;
      DateTime? fechaFinVotacion = votacion['fin'] != null ? DateTime.tryParse(votacion['fin'].toString()) : null;

      if (fechaInicioVotacion != null && fechaFinVotacion != null && fechaInicioVotacion.isAfter(fechaFinVotacion)) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La fecha de inicio no puede ser posterior a la fecha de fin'), backgroundColor: Colors.red));
        return;
      }

      final bool esPopular = votacion['votacionPopular'] == true || votacion['votacion_popular'] == true;
      final bool esExperta = votacion['votacionExperta'] == true || votacion['votacion_experta'] == true;
      final String mecanica = votacion['tipoMecanica'] ?? votacion['tipo_mecanica'] ?? 'ESTANDAR';
      final int idVotacion = votacion['id'] is int ? votacion['id'] : int.parse(votacion['id'].toString());
      final int? puntos = votacion['puntosMaximos'] != null ? int.tryParse(votacion['puntosMaximos'].toString()) : null;

      await _votacionService.editarVotacion(idVotacion, widget.idEvento, votacion['nombre'] ?? votacion['tipo'] ?? 'Sin nombre', fechaInicioVotacion, fechaFinVotacion, esPopular, esExperta, mecanica, puntos);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Guardado automáticamente'), duration: Duration(seconds: 1)));
    } catch (e) {
      debugPrint('Error al guardar votación: $e');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al guardar: $e'), backgroundColor: Colors.red));
    }
  }

  void _mostrarDialogoPremios(BuildContext context, dynamic votacion) {
    final int idVotacion = votacion['id'];
    final String nombreVotacion = votacion['nombre'] ?? votacion['tipo'] ?? 'Sin nombre';

    List<Map<String, dynamic>> premios = [];
    bool cargando = true;

    final nombreCtrl = TextEditingController();
    final ordenCtrl = TextEditingController();
    final cuantiaCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) {
          if (cargando) {
            _categoriaService.obtenerPremiosPorVotacion(idVotacion).then((data) {
              setStateDialog(() {
                premios = data; cargando = false; ordenCtrl.text = (premios.length + 1).toString();
              });
            }).catchError((_) { setStateDialog(() => cargando = false); });
          }

          return Dialog(
            backgroundColor: Colors.transparent,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  width: 500,
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), borderRadius: BorderRadius.circular(28), border: Border.all(color: Colors.white, width: 2)),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFFD97706).withOpacity(0.15), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.emoji_events_rounded, color: Color(0xFFD97706), size: 20)),
                          const SizedBox(width: 16),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Premios de la Categoría', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800)), Text(nombreVotacion, style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF6B7280)))])),
                          IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close_rounded)),
                        ],
                      ),
                      const SizedBox(height: 24),
                      if (cargando) const Center(child: CircularProgressIndicator())
                      else ...[
                        if (premios.isEmpty) Padding(padding: const EdgeInsets.only(bottom: 24), child: Text('No hay premios configurados todavía.', style: GoogleFonts.inter(color: const Color(0xFF9CA3AF))))
                        else ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 250),
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: premios.length,
                            itemBuilder: (_, i) {
                              final p = premios[i];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(color: Colors.white.withOpacity(0.8), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white)),
                                child: Row(
                                  children: [
                                    CircleAvatar(radius: 16, backgroundColor: const Color(0xFFD97706), child: Text('${p['orden']}', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white))),
                                    const SizedBox(width: 16),
                                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p['nombre'] ?? '', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700, color: const Color(0xFF111827))), if ((p['cuantia'] ?? '').isNotEmpty) Text(p['cuantia'], style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF6B7280)))])),
                                    IconButton(onPressed: () async { try { await _categoriaService.eliminarPremio(p['id'] as int); final actualizados = await _categoriaService.obtenerPremiosPorVotacion(idVotacion); setStateDialog(() { premios = actualizados; ordenCtrl.text = (premios.length + 1).toString(); }); } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red)); } }, icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444)), style: IconButton.styleFrom(backgroundColor: const Color(0xFFFEF2F2))),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        const Divider(height: 32),
                        Text('Añadir Nuevo Premio', style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 16, color: const Color(0xFF111827))),
                        const SizedBox(height: 16),
                        Form(
                          key: formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextFormField(controller: nombreCtrl, decoration: _inputDecGlass('Nombre del premio *'), validator: (v) => (v == null || v.trim().isEmpty) ? 'Obligatorio' : null),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(flex: 2, child: TextFormField(controller: ordenCtrl, decoration: _inputDecGlass('Orden *'), keyboardType: TextInputType.number, validator: (v) { if (v == null || v.trim().isEmpty) return 'Obligatorio'; if (int.tryParse(v) == null || int.parse(v) < 1) return 'Número positivo'; return null; })),
                                  const SizedBox(width: 12),
                                  Expanded(flex: 3, child: TextFormField(controller: cuantiaCtrl, decoration: _inputDecGlass('Cuantía / Trofeo (Opcional)'))),
                                ],
                              ),
                              const SizedBox(height: 24),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD97706), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), padding: const EdgeInsets.symmetric(vertical: 16)),
                                onPressed: cargando ? null : () async {
                                  if (!formKey.currentState!.validate()) return;
                                  try {
                                    await _categoriaService.crearPremioParaVotacion(idVotacion: idVotacion, nombre: nombreCtrl.text.trim(), orden: int.parse(ordenCtrl.text.trim()), cuantia: cuantiaCtrl.text.trim());
                                    final actualizados = await _categoriaService.obtenerPremiosPorVotacion(idVotacion);
                                    setStateDialog(() { premios = actualizados; nombreCtrl.clear(); cuantiaCtrl.clear(); ordenCtrl.text = (premios.length + 1).toString(); });
                                  } catch (e) {
                                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
                                  }
                                },
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: Text('Añadir Premio', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 15)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _confirmarFinalizacionVotacion(BuildContext context, dynamic votacion) {
    if (votacion == null || votacion['id'] == null) return;
    final int idVotacion = votacion['id'] is int ? votacion['id'] : int.parse(votacion['id'].toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Finalizar Votación', style: GoogleFonts.inter(fontWeight: FontWeight.w800)),
        content: Text('¿Estás seguro de que quieres finalizar la votación?\n\nEsta acción no se puede deshacer y no se permitirán más votos.', style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF374151))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancelar', style: GoogleFonts.inter(color: const Color(0xFF6B7280), fontWeight: FontWeight.w600))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await _votacionService.finalizarVotacion(idVotacion);
                if (mounted) {
                  _cargarVotaciones();
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Votación finalizada')));
                }
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al finalizar: $e'), backgroundColor: Colors.red));
              }
            },
            child: const Text('Finalizar Definitivamente'),
          ),
        ],
      ),
    );
  }

  void _confirmarEliminacionVotacion(BuildContext context, dynamic idVotacionObj) {
    if (idVotacionObj == null) return;
    final int idVotacion = idVotacionObj is int ? idVotacionObj : int.parse(idVotacionObj.toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Eliminar Votación', style: GoogleFonts.inter(fontWeight: FontWeight.w800)),
        content: Text('¿Seguro? Todos los votos asociados se eliminarán de forma permanente.', style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF374151))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancelar', style: GoogleFonts.inter(color: const Color(0xFF6B7280), fontWeight: FontWeight.w600))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await _votacionService.eliminarVotacion(idVotacion);
                if (mounted) {
                  _cargarVotaciones();
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Votación eliminada')));
                }
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
              }
            },
            child: const Text('Sí, Eliminar'),
          ),
        ],
      ),
    );
  }

  void _mostrarModalAsignar(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              width: 500,
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), borderRadius: BorderRadius.circular(28), border: Border.all(color: Colors.white, width: 2)),
              child: ModalAsignarUsuario(idEvento: widget.idEvento), // Se asume que este widget ya maneja su propio padding/constraints
            ),
          ),
        ),
      ),
    ).then((_) {
      setState(() { _futureParticipantes = _eventoService.obtenerParticipantes(widget.idEvento); });
    });
  }

  void _confirmarEliminacionEvento(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Eliminar Evento', style: GoogleFonts.inter(fontWeight: FontWeight.w800, color: const Color(0xFFEF4444))),
        content: Text(
          '¿Estás seguro de que quieres eliminar "${_nombreController.text}"?\n\nTodos los votaciones, participantes y datos asociados se eliminarán de forma permanente.',
          style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF374151)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancelar', style: GoogleFonts.inter(color: const Color(0xFF6B7280), fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await _eventoService.eliminarEvento(widget.idEvento);
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Evento eliminado'), backgroundColor: Color(0xFF10B981)));
                }
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al eliminar: $e'), backgroundColor: const Color(0xFFEF4444)));
              }
            },
            child: Text('Sí, Eliminar', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _confirmarEliminacionParticipante(BuildContext context, int idParticipante, String nombre) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('¿Eliminar participante?', style: GoogleFonts.inter(fontWeight: FontWeight.w800)),
        content: Text('¿Estás seguro de que quieres quitar a $nombre del evento?', style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF374151))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancelar', style: GoogleFonts.inter(color: const Color(0xFF6B7280), fontWeight: FontWeight.w600))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await _eventoService.eliminarParticipante(idParticipante);
                if (mounted) {
                  setState(() { _futureParticipantes = _eventoService.obtenerParticipantes(widget.idEvento); });
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Participante eliminado')));
                }
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
              }
            },
            child: const Text('Sí, Eliminar'),
          ),
        ],
      ),
    );
  }
}