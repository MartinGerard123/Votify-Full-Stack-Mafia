import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/EventoDTO.dart';
import '../models/RankingDTO.dart';
import '../models/VotacionDTO.dart';
import '../services/RankingService.dart';
import '../services/ganador_manual_service.dart';
import '../widgets/app_sidebar.dart';
import '../widgets/app_dialog.dart';
import '../services/session_manager.dart';
import 'login_screen.dart';

class RankingScreen extends StatefulWidget {
  final int? idEvento;
  final String? nombreEvento;
  final String? rolUsuario;

  const RankingScreen({super.key, this.idEvento, this.nombreEvento, this.rolUsuario});

  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> with TickerProviderStateMixin {
  final RankingService _rankingService = RankingService();
  final GanadorManualService _ganadorManualService = GanadorManualService();

  List<EventoDTO> _eventos = [];
  int? _eventoId;
  String? _eventoNombre;

  List<VotacionDTO> _votaciones = [];
  VotacionDTO? _votacionSeleccionada;
  String? _tipoRanking;

  bool _isLoading = false;
  List<RankingDTO>? _rankingData;

  // Ganador manual
  List<Map<String, dynamic>> _ganadoresManuales = [];
  bool _tieneGanadoresManuales = false;

  late AnimationController _bgController;
  late AnimationController _staggerController;

  bool get _puedeAsignarGanadores {
    final rol = widget.rolUsuario?.toUpperCase();
    return rol == 'ORGANIZADOR' || rol == 'JURADO';
  }

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
    _staggerController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

    if (widget.idEvento != null) {
      _eventoId = widget.idEvento;
      _eventoNombre = widget.nombreEvento;
      _cargarVotaciones(widget.idEvento!);
    } else {
      _cargarEventos();
    }
  }

  @override
  void dispose() {
    _bgController.dispose();
    _staggerController.dispose();
    super.dispose();
  }

  void _cargarEventos() async {
    try {
      final e = await _rankingService.obtenerEventos();
      if (mounted) setState(() => _eventos = e);
    } catch (_) {}
  }

  void _cargarVotaciones(int idEvento) async {
    setState(() { _votaciones = []; _votacionSeleccionada = null; _tipoRanking = null; _rankingData = null; _ganadoresManuales = []; _tieneGanadoresManuales = false; });
    try {
      final v = await _rankingService.obtenerVotacionesPorEvento(idEvento);
      if (mounted) setState(() => _votaciones = v);
    } catch (_) {}
  }

  void _seleccionarVotacion(VotacionDTO v) {
    String? tipo;
    if (v.votacionExperta && !v.votacionPopular) {
      tipo = 'EXPERTA';
    } else if (v.votacionPopular) {
      tipo = 'POPULAR';
    }
    setState(() { _votacionSeleccionada = v; _tipoRanking = tipo; _rankingData = null; _ganadoresManuales = []; _tieneGanadoresManuales = false; });
    _cargarRanking(v.id, tipo);
    _cargarGanadoresManuales(v.id);
  }

  void _seleccionarTipo(String tipo) {
    if (_votacionSeleccionada == null) return;
    setState(() { _tipoRanking = tipo; _rankingData = null; });
    _cargarRanking(_votacionSeleccionada!.id, tipo);
  }

  Future<void> _cargarRanking(int idVotacion, String? tipo) async {
    setState(() => _isLoading = true);
    try {
      final data = await _rankingService.obtenerRanking(idVotacion, tipo);
      if (!mounted) return;
      setState(() { _rankingData = data; _isLoading = false; });
      _staggerController.forward(from: 0.0);
    } catch (_) {
      if (mounted) setState(() { _isLoading = false; _rankingData = []; });
    }
  }

  Future<void> _cargarGanadoresManuales(int idVotacion) async {
    try {
      final tiene = await _ganadorManualService.tieneGanadoresManuales(idVotacion);
      final ganadores = await _ganadorManualService.obtenerGanadoresManuales(idVotacion);
      if (mounted) {
        setState(() {
          _tieneGanadoresManuales = tiene;
          _ganadoresManuales = ganadores;
        });
      }
    } catch (_) {}
  }

  void _mostrarDialogoAsignarGanador() {
    if (_rankingData == null || _rankingData!.isEmpty || _votacionSeleccionada == null) return;

    int? idProyectoSeleccionado;
    int posicion = 1;
    final justificacionController = TextEditingController();

    void _mostrarDialogoAsignarGanador() {
  if (_rankingData == null || _rankingData!.isEmpty || _votacionSeleccionada == null) return;

  int? idProyectoSeleccionado;
  int posicion = 1;
  final justificacionController = TextEditingController();
  final posicionController = TextEditingController(text: '1');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxWidth: 400),
                decoration: BoxDecoration(
                  color: const Color(0xFF1C0900).withOpacity(0.95),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.1), width: 1.5),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                      child: Row(
                        children: [
                          const Icon(Icons.emoji_events_rounded, color: Color(0xFFD97706), size: 22),
                          const SizedBox(width: 10),
                          Text(
                            'Asignar Ganador Manual',
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 17,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Divider(color: Colors.white.withOpacity(0.08), height: 1),
                    // Body
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Label
                          Text(
                            'PROYECTO GANADOR',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withOpacity(0.4),
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<int>(
                            dropdownColor: const Color(0xFF2C1500),
                            style: GoogleFonts.inter(color: Colors.white, fontSize: 13),
                            decoration: InputDecoration(
                              hintText: 'Selecciona un proyecto...',
                              hintStyle: GoogleFonts.inter(
                                color: Colors.white.withOpacity(0.3),
                                fontSize: 13,
                              ),
                              filled: true,
                              fillColor: Colors.white.withOpacity(0.06),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: Color(0xFFD97706), width: 1.5),
                              ),
                            ),
                            value: idProyectoSeleccionado,
                            items: _rankingData!.map((r) => DropdownMenuItem(
                              value: r.idProyecto,
                              child: Text(r.tituloProyecto,
                                  style: GoogleFonts.inter(color: Colors.white, fontSize: 13)),
                            )).toList(),
                            onChanged: (val) => setStateDialog(() => idProyectoSeleccionado = val),
                            icon: Icon(Icons.keyboard_arrow_down_rounded,
                                color: Colors.white.withOpacity(0.4)),
                          ),
                          const SizedBox(height: 20),
                          // Posicion
                          Text(
                            'POSICIÓN',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withOpacity(0.4),
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: posicionController,
                            style: GoogleFonts.inter(color: Colors.white, fontSize: 13),
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              hintText: '1 = primer lugar',
                              hintStyle: GoogleFonts.inter(
                                color: Colors.white.withOpacity(0.3),
                                fontSize: 13,
                              ),
                              filled: true,
                              fillColor: Colors.white.withOpacity(0.06),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: Color(0xFFD97706), width: 1.5),
                              ),
                            ),
                            onChanged: (val) => posicion = int.tryParse(val) ?? 1,
                          ),
                          const SizedBox(height: 20),
                          // Justificacion
                          Text(
                            'JUSTIFICACIÓN',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withOpacity(0.4),
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: justificacionController,
                            style: GoogleFonts.inter(color: Colors.white, fontSize: 13),
                            maxLines: 3,
                            decoration: InputDecoration(
                              hintText: 'Opcional...',
                              hintStyle: GoogleFonts.inter(
                                color: Colors.white.withOpacity(0.3),
                                fontSize: 13,
                              ),
                              filled: true,
                              fillColor: Colors.white.withOpacity(0.06),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: Color(0xFFD97706), width: 1.5),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(color: Colors.white.withOpacity(0.08), height: 1),
                    // Actions
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => Navigator.pop(ctx),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 13),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.06),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                                ),
                                child: Text(
                                  'Cancelar',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white.withOpacity(0.5),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: GestureDetector(
                              onTap: idProyectoSeleccionado == null ? null : () async {
                                try {
                                  await _ganadorManualService.asignarGanador(
                                    _votacionSeleccionada!.id,
                                    idProyectoSeleccionado!,
                                    posicion,
                                    justificacionController.text,
                                  );
                                  if (mounted) {
                                    Navigator.pop(ctx);
                                    _cargarGanadoresManuales(_votacionSeleccionada!.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Ganador asignado correctamente'),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                                    );
                                  }
                                }
                              },
                              child: AnimatedOpacity(
                                opacity: idProyectoSeleccionado == null ? 0.4 : 1.0,
                                duration: const Duration(milliseconds: 150),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 13),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFFD97706), Color(0xFFF59E0B)],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: idProyectoSeleccionado != null
                                        ? [BoxShadow(
                                            color: const Color(0xFFD97706).withOpacity(0.4),
                                            blurRadius: 10,
                                            offset: const Offset(0, 3),
                                          )]
                                        : [],
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.emoji_events_rounded, color: Colors.white, size: 15),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Asignar',
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.inter(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
}
  }

  void _confirmarRevertir() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C0900),
        title: Text('Revertir a automatico', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w700)),
        content: Text('Se eliminaran todos los ganadores manuales. Estas seguro?',
            style: TextStyle(color: Colors.white.withOpacity(0.7))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancelar', style: TextStyle(color: Colors.white.withOpacity(0.5)))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              try {
                await _ganadorManualService.revertirAAutomatico(_votacionSeleccionada!.id);
                if (mounted) {
                  Navigator.pop(ctx);
                  _cargarGanadoresManuales(_votacionSeleccionada!.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Revertido al ranking automatico'), backgroundColor: Colors.orange),
                  );
                }
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
              }
            },
            child: const Text('Revertir'),
          ),
        ],
      ),
    );
  }

  void _cerrarSesion() async {
    final confirmar = await mostrarConfirmacion(
      context,
      'Estas seguro de que quieres cerrar sesion?',
      titulo: 'Cerrar Sesion',
      textoConfirmar: 'Cerrar sesion',
      icono: Icons.logout_rounded,
      isDark: true,
    );
    if (confirmar != true) return;
    await SessionManager.logout();
    if (mounted) {
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const LoginScreen()), (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          _buildAnimatedBackground(),
          SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSidebar(
                  activePage: 'rankings',
                  isDark: true,
                  onDashboard: () => Navigator.pop(context),
                  onRankings: () {},
                  onLogout: _cerrarSesion,
                ),
                Expanded(child: _buildMain()),
                _buildRightPanel(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedBackground() {
    return AnimatedBuilder(
      animation: _bgController,
      builder: (_, __) {
        final t = _bgController.value * 2 * math.pi;
        final y1 = math.sin(t * 1.0) * 90;
        final x1 = math.cos(t * 0.7) * 75;
        final y2 = math.cos(t * 1.3 + math.pi) * 100;
        final x2 = math.sin(t * 0.9 + math.pi) * 80;
        final y3 = math.sin(t * 0.8 + math.pi / 2) * 70;
        final x3 = math.cos(t * 1.1 + math.pi / 3) * 60;
        final y4 = math.cos(t * 1.5 + math.pi / 4) * 55;
        final x4 = math.sin(t * 0.6 + math.pi / 6) * 65;

        return Stack(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1C0900), Color(0xFF080200), Color(0xFF1A0500)],
                  stops: [0.0, 0.5, 1.0],
                ),
              ),
            ),
            Positioned(top: -120 + y1, left: -100 + x1,
              child: Container(width: 580, height: 580,
                decoration: BoxDecoration(shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [const Color(0xFFF97316).withOpacity(0.32), const Color(0xFFF97316).withOpacity(0.0)])))),
            Positioned(bottom: -100 + y2, right: -80 + x2,
              child: Container(width: 500, height: 500,
                decoration: BoxDecoration(shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [const Color(0xFFDC2626).withOpacity(0.26), const Color(0xFFDC2626).withOpacity(0.0)])))),
            Positioned(top: 180 + y3, right: 180 + x3,
              child: Container(width: 340, height: 340,
                decoration: BoxDecoration(shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [const Color(0xFFFBBF24).withOpacity(0.18), const Color(0xFFFBBF24).withOpacity(0.0)])))),
            Positioned(top: 60 + y4, right: -40 + x4,
              child: Container(width: 220, height: 220,
                decoration: BoxDecoration(shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [const Color(0xFFFFD700).withOpacity(0.14), const Color(0xFFFFD700).withOpacity(0.0)])))),
          ],
        );
      },
    );
  }

  Widget _buildMain() {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Rankings',
              style: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white,
                  shadows: [Shadow(color: Colors.black.withOpacity(0.3), blurRadius: 10)])),
          const SizedBox(height: 4),
          Text(_eventoNombre ?? 'Selecciona un evento',
              style: GoogleFonts.inter(fontSize: 14, color: Colors.white.withOpacity(0.5), fontWeight: FontWeight.w500)),
          // Panel de ganadores manuales
          if (_tieneGanadoresManuales && _ganadoresManuales.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              margin: const EdgeInsets.only(right: 24),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFD97706).withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFD97706).withOpacity(0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.emoji_events, color: Color(0xFFD97706), size: 14),
                    const SizedBox(width: 6),
                    Text('Ganadores asignados manualmente',
                        style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.white)),
                  ]),
                  const SizedBox(height: 6),
                  ..._ganadoresManuales.map((g) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(children: [
                      Container(
                        width: 20, height: 20,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(color: Color(0xFFD97706), shape: BoxShape.circle),
                        child: Text('${g['posicion']}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(g['nombreProyecto'] ?? '', style: GoogleFonts.inter(fontSize: 12, color: Colors.white))),
                      if (_puedeAsignarGanadores)
                        GestureDetector(
                          onTap: () async {
                            await _ganadorManualService.eliminarGanador(g['id']);
                            _cargarGanadoresManuales(_votacionSeleccionada!.id);
                          },
                          child: const Icon(Icons.close, size: 14, color: Colors.redAccent),
                        ),
                    ]),
                  )).toList(),
                ],
              ),
            ),
          ],
          const SizedBox(height: 28),
          Expanded(child: _buildTableArea()),
        ],
      ),
    );
  }

  Widget _buildTableArea() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2));
    }
    if (_rankingData == null) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          AnimatedBuilder(
            animation: _bgController,
            builder: (_, __) {
              final t = _bgController.value;
              final angle = t * 2 * math.pi;
              return ShaderMask(
                shaderCallback: (bounds) => LinearGradient(
                  colors: const [Color(0xFFFFD700), Color(0xFFFFA040), Color(0xFFFFD700)],
                  stops: const [0.0, 0.5, 1.0],
                  begin: Alignment(math.cos(angle), math.sin(angle)),
                  end: Alignment(math.cos(angle + math.pi), math.sin(angle + math.pi)),
                ).createShader(bounds),
                child: const Icon(Icons.emoji_events_rounded, size: 68, color: Colors.white),
              );
            },
          ),
          const SizedBox(height: 20),
          Text(
            _eventoId == null ? 'Elige un evento\ny una votacion' : 'Elige una votacion\npara ver el ranking',
            style: GoogleFonts.inter(fontSize: 16, color: Colors.white.withOpacity(0.35), fontWeight: FontWeight.w500, height: 1.6),
            textAlign: TextAlign.center,
          ),
        ]),
      );
    }
    if (_rankingData!.isEmpty) {
      return Center(child: Text('Sin datos para esta votacion',
          style: GoogleFonts.inter(fontSize: 15, color: Colors.white.withOpacity(0.45))));
    }
    return _buildGlassTable(_rankingData!);
  }

  Widget _buildGlassTable(List<RankingDTO> ranking) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          margin: const EdgeInsets.only(right: 24),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withOpacity(0.12), width: 1.5),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 22, 28, 16),
                child: Row(
                  children: [
                    SizedBox(width: 52, child: Text('Pos.', style: _headerStyle)),
                    Expanded(child: Text('Proyecto', style: _headerStyle)),
                    Text('Puntos', style: _headerStyle),
                  ],
                ),
              ),
              Divider(color: Colors.white.withOpacity(0.1), height: 1),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  itemCount: ranking.length,
                  separatorBuilder: (_, __) => Divider(color: Colors.white.withOpacity(0.06), height: 1),
                  itemBuilder: (_, i) => _buildAnimatedRow(ranking[i], i, ranking.length),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  TextStyle get _headerStyle => GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w800,
      color: Colors.white.withOpacity(0.4), letterSpacing: 1.2);

  Widget _buildAnimatedRow(RankingDTO entry, int index, int total) {
    final span = total > 1 ? 0.65 / total : 0.65;
    final start = (index * span).clamp(0.0, 0.8);
    final end = (start + 0.4).clamp(0.0, 1.0);

    final slide = Tween<Offset>(begin: const Offset(-0.5, 0), end: Offset.zero).animate(
      CurvedAnimation(parent: _staggerController, curve: Interval(start, end, curve: Curves.easeOutCubic)),
    );
    final fade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _staggerController, curve: Interval(start, end, curve: Curves.easeOut)),
    );

    return SlideTransition(
      position: slide,
      child: FadeTransition(opacity: fade, child: _buildRow(entry, index)),
    );
  }

  Widget _buildRow(RankingDTO entry, int index) {
    final esGanadorManual = _ganadoresManuales.any((g) => g['idProyecto'] == entry.idProyecto);

    if (index == 0) return _buildMedalRow(entry, 0, const Color(0xFFFFD700), const Color(0xFFFFF8DC), '🥇', esGanadorManual);
    if (index == 1) return _buildMedalRow(entry, 1, const Color(0xFFB0BEC5), const Color(0xFFF5F5F5), '🥈', esGanadorManual);
    if (index == 2) return _buildMedalRow(entry, 2, const Color(0xFFCD7F32), const Color(0xFFFFE0B2), '🥉', esGanadorManual);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
      child: Row(
        children: [
          SizedBox(width: 52, child: Text('${index + 1}',
              style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white.withOpacity(0.35)))),
          Expanded(child: Row(children: [
            Text(entry.tituloProyecto,
                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.white.withOpacity(0.8)),
                overflow: TextOverflow.ellipsis),
            if (esGanadorManual) ...[
              const SizedBox(width: 6),
              const Icon(Icons.emoji_events, color: Color(0xFFD97706), size: 14),
            ],
          ])),
          const SizedBox(width: 16),
          Text(entry.puntuacionTotal.toStringAsFixed(1),
              style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white.withOpacity(0.5))),
        ],
      ),
    );
  }

  Widget _buildMedalRow(RankingDTO entry, int index, Color medalColor, Color glowColor, String emoji, bool esGanadorManual) {
    return AnimatedBuilder(
      animation: _bgController,
      builder: (_, __) {
        final pulse = 0.5 + math.sin(_bgController.value * 2 * math.pi * 1.5) * 0.5;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                medalColor.withOpacity(0.18 + pulse * 0.08),
                medalColor.withOpacity(0.06),
                Colors.transparent,
              ],
            ),
            border: Border.all(color: medalColor.withOpacity(0.25 + pulse * 0.1), width: 1),
            boxShadow: [BoxShadow(color: medalColor.withOpacity(0.12 + pulse * 0.08), blurRadius: 16, spreadRadius: 0)],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              SizedBox(width: 44, child: Text(emoji, style: const TextStyle(fontSize: 24))),
              Expanded(
                child: Row(children: [
                  Expanded(child: Text(entry.tituloProyecto,
                      style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700,
                          color: Colors.white, shadows: [Shadow(color: medalColor.withOpacity(0.6), blurRadius: 8)]),
                      overflow: TextOverflow.ellipsis)),
                  if (esGanadorManual) ...[
                    const SizedBox(width: 6),
                    const Tooltip(
                      message: 'Ganador asignado manualmente',
                      child: Icon(Icons.emoji_events, color: Color(0xFFD97706), size: 16),
                    ),
                  ],
                ]),
              ),
              const SizedBox(width: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: medalColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(color: medalColor.withOpacity(0.4 + pulse * 0.15)),
                  boxShadow: [BoxShadow(color: medalColor.withOpacity(0.15 + pulse * 0.1), blurRadius: 10)],
                ),
                child: Text(entry.puntuacionTotal.toStringAsFixed(1),
                    style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w800,
                        color: medalColor, shadows: [Shadow(color: medalColor.withOpacity(0.6), blurRadius: 6)])),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRightPanel() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          width: 260,
          margin: const EdgeInsets.only(top: 24, right: 24, bottom: 24),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.55),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withOpacity(0.08), width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Filtros', style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
              const SizedBox(height: 4),
              Text('Selecciona evento y votacion', style: GoogleFonts.inter(fontSize: 11, color: Colors.white.withOpacity(0.35))),
              const SizedBox(height: 26),

              if (widget.idEvento == null) ...[
                _label('EVENTO'),
                const SizedBox(height: 8),
                _GlassDropdown(
                  value: _eventoId != null ? _eventos.where((e) => e.id == _eventoId).map((e) => e.nombre).firstOrNull : null,
                  hint: 'Elige un evento...',
                  items: _eventos.map((e) => e.nombre).toList(),
                  onSelect: (nombre) {
                    final ev = _eventos.firstWhere((e) => e.nombre == nombre);
                    setState(() { _eventoId = ev.id; _eventoNombre = ev.nombre; });
                    _cargarVotaciones(ev.id);
                  },
                ),
                const SizedBox(height: 18),
              ] else ...[
                _label('EVENTO'),
                const SizedBox(height: 8),
                _fixedChip(_eventoNombre ?? ''),
                const SizedBox(height: 18),
              ],

              _label('VOTACION'),
              const SizedBox(height: 8),
              _GlassDropdown(
                value: _votacionSeleccionada?.nombre,
                hint: _eventoId == null ? 'Primero elige evento' : 'Elige votacion...',
                items: _votaciones.map((v) => v.nombre).toList(),
                enabled: _eventoId != null && _votaciones.isNotEmpty,
                onSelect: (nombre) => _seleccionarVotacion(_votaciones.firstWhere((v) => v.nombre == nombre)),
              ),

              if (_votacionSeleccionada != null &&
                  _votacionSeleccionada!.votacionPopular &&
                  _votacionSeleccionada!.votacionExperta) ...[
                const SizedBox(height: 18),
                _label('TIPO DE RANKING'),
                const SizedBox(height: 8),
                Row(children: [
                  _toggleBtn('POPULAR', 'Publico'),
                  const SizedBox(width: 8),
                  _toggleBtn('EXPERTA', 'Jurado'),
                ]),
              ],

              // Botones ganador manual
              if (_rankingData != null && _rankingData!.isNotEmpty && _puedeAsignarGanadores) ...[
                const SizedBox(height: 18),
                GestureDetector(
                  onTap: _mostrarDialogoAsignarGanador,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFFD97706), Color(0xFFF59E0B)]),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [BoxShadow(color: const Color(0xFFD97706).withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 3))],
                    ),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.emoji_events_rounded, color: Colors.white, size: 16),
                      const SizedBox(width: 8),
                      Text('Asignar Ganador', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
                    ]),
                  ),
                ),
                if (_tieneGanadoresManuales) ...[
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: _confirmarRevertir,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red.withOpacity(0.3)),
                      ),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Icon(Icons.undo_rounded, color: Colors.redAccent, size: 14),
                        const SizedBox(width: 6),
                        Text('Revertir', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.redAccent)),
                      ]),
                    ),
                  ),
                ],
              ],

              const Spacer(),

              if (_rankingData != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withOpacity(0.08)),
                      ),
                      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text('Proyectos', style: GoogleFonts.inter(fontSize: 12, color: Colors.white.withOpacity(0.4))),
                        Text('${_rankingData!.length}', style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                      ]),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 0),
    child: Text(text, style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w800,
        color: Colors.white.withOpacity(0.3), letterSpacing: 1.4)),
  );

  Widget _fixedChip(String value) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.06),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.white.withOpacity(0.08)),
    ),
    child: Text(value, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white), overflow: TextOverflow.ellipsis),
  );

  Widget _toggleBtn(String tipo, String label) {
    final isActive = _tipoRanking == tipo;
    return Expanded(
      child: GestureDetector(
        onTap: () => _seleccionarTipo(tipo),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: isActive ? Colors.white.withOpacity(0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: isActive ? Colors.white.withOpacity(0.25) : Colors.white.withOpacity(0.08)),
          ),
          child: Text(label, textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700,
                  color: isActive ? Colors.white : Colors.white.withOpacity(0.35))),
        ),
      ),
    );
  }
}

// ─── Dropdown glass liquid minimalista ───────────────────────────────────────

class _GlassDropdown extends StatefulWidget {
  final String? value;
  final String hint;
  final List<String> items;
  final void Function(String)? onSelect;
  final bool enabled;

  const _GlassDropdown({
    required this.hint,
    required this.items,
    this.value,
    this.onSelect,
    this.enabled = true,
  });

  @override
  State<_GlassDropdown> createState() => _GlassDropdownState();
}

class _GlassDropdownState extends State<_GlassDropdown> with SingleTickerProviderStateMixin {
  bool _open = false;
  late AnimationController _ctrl;
  late Animation<double> _sizeFactor;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 220));
    _sizeFactor = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _toggle() {
    if (!widget.enabled || widget.items.isEmpty) return;
    if (_open) {
      _ctrl.reverse().then((_) { if (mounted) setState(() => _open = false); });
    } else {
      setState(() => _open = true);
      _ctrl.forward();
    }
  }

  void _select(String item) {
    _ctrl.reverse().then((_) { if (mounted) setState(() => _open = false); });
    widget.onSelect?.call(item);
  }

  @override
  Widget build(BuildContext context) {
    final hasValue = widget.value != null;
    final canOpen = widget.enabled && widget.items.isNotEmpty;

    return Column(
      children: [
        GestureDetector(
          onTap: _toggle,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                decoration: BoxDecoration(
                  color: _open
                      ? Colors.white.withOpacity(0.12)
                      : Colors.white.withOpacity(hasValue ? 0.08 : 0.04),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _open
                        ? Colors.white.withOpacity(0.2)
                        : Colors.white.withOpacity(canOpen ? 0.1 : 0.04),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.value ?? widget.hint,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: hasValue ? FontWeight.w600 : FontWeight.w400,
                          color: hasValue ? Colors.white : Colors.white.withOpacity(canOpen ? 0.4 : 0.2),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 220),
                      child: Icon(Icons.keyboard_arrow_down_rounded,
                          color: Colors.white.withOpacity(canOpen ? 0.4 : 0.15), size: 18),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        SizeTransition(
          sizeFactor: _sizeFactor,
          axisAlignment: -1,
          child: FadeTransition(
            opacity: _fade,
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    constraints: const BoxConstraints(maxHeight: 200),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white.withOpacity(0.1)),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      itemCount: widget.items.length,
                      separatorBuilder: (_, __) => Divider(color: Colors.white.withOpacity(0.06), height: 1),
                      itemBuilder: (_, i) {
                        final item = widget.items[i];
                        final isSelected = item == widget.value;
                        return GestureDetector(
                          onTap: () => _select(item),
                          child: Container(
                            color: isSelected ? Colors.white.withOpacity(0.08) : Colors.transparent,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(item,
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                                        color: isSelected ? Colors.white : Colors.white.withOpacity(0.7),
                                      ),
                                      overflow: TextOverflow.ellipsis),
                                ),
                                if (isSelected)
                                  Icon(Icons.check_rounded, size: 14, color: Colors.white.withOpacity(0.6)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}