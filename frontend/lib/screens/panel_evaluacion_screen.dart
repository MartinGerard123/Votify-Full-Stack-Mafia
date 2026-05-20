import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../services/session_manager.dart';
import '../services/voto_service.dart';
import '../services/criterio_service.dart';
import '../models/voto_bulk_dto.dart';
import '../models/votacion_criterio_dto.dart';

class PanelEvaluacionScreen extends StatefulWidget {
  final int idProyecto;
  final int idEvento;
  final String tituloProyecto;
  final int idVotacion;
  final String descripcionProyecto;

  const PanelEvaluacionScreen({
    super.key,
    required this.idProyecto,
    required this.idEvento,
    required this.idVotacion,
    required this.tituloProyecto,
    required this.descripcionProyecto,
  });

  @override
  State<PanelEvaluacionScreen> createState() => _PanelEvaluacionScreenState();
}

class _PanelEvaluacionScreenState extends State<PanelEvaluacionScreen> with TickerProviderStateMixin {
  final _votoService = VotoService();
  final _criterioService = CriterioService();
  final _comentarioController = TextEditingController();
  final _repartoController = TextEditingController();

  int _puntuacionSeleccionada = 0;
  double _puntosReparto = 0;
  int? _posicionRanking;
  double _puntosGastadosAnteriormente = 0.0;
  List<dynamic> _sesionesVotacion = [];
  bool _enviando = false;
  bool _cargandoSesiones = true;

  List<VotacionCriterioDTO> _criteriosMulticriterio = [];
  Map<int, double> _notasMulticriterio = {};
  List<double> _puntuacionesEmitidasRanking = [];

  // Animaciones de fondo
  late AnimationController _bgController;
  late Animation<Offset> _orb1Animation;
  late Animation<Offset> _orb2Animation;

  @override
  void initState() {
    super.initState();
    
    // Configuración del fondo animado
    _bgController = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat(reverse: true);
    _orb1Animation = Tween<Offset>(begin: const Offset(-0.1, -0.2), end: const Offset(0.2, 0.3)).animate(CurvedAnimation(parent: _bgController, curve: Curves.easeInOutSine));
    _orb2Animation = Tween<Offset>(begin: const Offset(0.2, 0.2), end: const Offset(-0.3, -0.1)).animate(CurvedAnimation(parent: _bgController, curve: Curves.easeInOutSine));

    _cargarSesiones();
  }

  @override
  void dispose() {
    _comentarioController.dispose();
    _repartoController.dispose();
    _bgController.dispose();
    super.dispose();
  }

  Future<void> _cargarSesiones() async {
    try {
      final sesiones = await _votoService.obtenerSesionesVotacion(widget.idEvento);
      setState(() {
        _sesionesVotacion = sesiones;
        _cargandoSesiones = false;
      });
      _cargarPuntosGastadosSiEsReparto(widget.idVotacion);
      if (_obtenerMecanicaActual() == 'MULTICRITERIO') {
        await _cargarCriteriosMulticriterio(widget.idVotacion);
      }
      if (_obtenerMecanicaActual() == 'RANKING') {
        await _cargarPuntuacionesEmitidasRanking(widget.idVotacion);
      }
    } catch (e) {
      setState(() => _cargandoSesiones = false);
    }
  }

  Future<void> _cargarPuntosGastadosSiEsReparto(int idVotacion) async {
    final s = _sesionesVotacion.firstWhere((v) => v['id'] == idVotacion, orElse: () => null);
    if (s != null && s['tipoMecanica'] == 'REPARTO') {
      try {
        final int idUsr = SessionManager.idUsuario ?? 0;
        final gastados = await _votoService.obtenerPuntosGastados(idVotacion, idUsr);
        if (mounted) setState(() => _puntosGastadosAnteriormente = gastados);
      } catch (e) {}
    }
  }

  Future<void> _cargarPuntuacionesEmitidasRanking(int idVotacion) async {
    try {
      final int idUsr = SessionManager.idUsuario ?? 0;
      final url = Uri.parse(
        'http://127.0.0.1:8080/api/votaciones/$idVotacion/puntuaciones-emitidas/usuario/$idUsr',
      );
      final response = await http.get(url, headers: {
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Bearer ${SessionManager.token}',
      });
      if (response.statusCode == 200) {
        final List<dynamic> datos = json.decode(response.body);
        if (mounted) {
          setState(() {
            _puntuacionesEmitidasRanking = datos.map((e) => (e as num).toDouble()).toList();
          });
        }
      }
    } catch (e) {
      debugPrint('Error obteniendo puntuaciones ranking: $e');
    }
  }

  Future<void> _cargarCriteriosMulticriterio(int idVotacion) async {
    try {
      final criterios = await _criterioService.obtenerCriteriosDeVotacion(idVotacion);
      if (mounted) {
        setState(() { _criteriosMulticriterio = criterios; });
      }
    } catch (e) {}
  }

  String _obtenerMecanicaActual() {
    if (_sesionesVotacion.isEmpty) return 'ESTANDAR';
    final s = _sesionesVotacion.firstWhere((v) => v['id'] == widget.idVotacion, orElse: () => null);
    return s != null ? (s['tipoMecanica'] ?? 'ESTANDAR') : 'ESTANDAR';
  }

  Future<void> _enviarVoto() async {
    final mecanica = _obtenerMecanicaActual();

    if (mecanica == 'MULTICRITERIO') {
      for (final c in _criteriosMulticriterio) {
        final nota = _notasMulticriterio[c.idCriterio];
        if (nota == null) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ingresa una nota para: ${c.nombre}')));
          return;
        }
        if (nota < c.valorMin || nota > c.valorMax) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('La nota de "${c.nombre}" debe estar entre ${c.valorMin.toStringAsFixed(0)} y ${c.valorMax.toStringAsFixed(0)}')));
          return;
        }
      }

      final notas = _criteriosMulticriterio.map((c) => {'idCriterio': c.idCriterio, 'nota': _notasMulticriterio[c.idCriterio]!}).toList();

      setState(() => _enviando = true);
      try {
        await _votoService.enviarVotoMulticriterio(
          idUsuario: SessionManager.idUsuario ?? 0,
          idVotacion: widget.idVotacion,
          idProyecto: widget.idProyecto,
          comentario: _comentarioController.text.isNotEmpty ? _comentarioController.text : null,
          notas: notas,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('¡Evaluación enviada con éxito!'), backgroundColor: Color(0xFF10B981)));
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: const Color(0xFFEF4444)));
      } finally {
        if (mounted) setState(() => _enviando = false);
      }
      return;
    }

    double puntuacionFinal = 0;

    if (mecanica == 'ESTANDAR') {
      if (_puntuacionSeleccionada == 0) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selecciona una puntuación del 1 al 10')));
        return;
      }
      puntuacionFinal = _puntuacionSeleccionada.toDouble();
    } else if (mecanica == 'REPARTO') {
      if (_puntosReparto <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Asigna una cantidad de puntos válida')));
        return;
      }

      double puntosMaximos = 100.0;
      final s = _sesionesVotacion.firstWhere((v) => v['id'] == widget.idVotacion, orElse: () => null);
      if (s != null && s['puntosMaximos'] != null) {
        puntosMaximos = (s['puntosMaximos'] as num).toDouble();
      }
      double restantes = puntosMaximos - _puntosGastadosAnteriormente;
      if (_puntosReparto > restantes) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No tienes suficientes puntos (Máximo disponible: ${restantes.toInt()})')));
        return;
      }
      puntuacionFinal = _puntosReparto;
    } else if (mecanica == 'RANKING') {
      if (_posicionRanking == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selecciona una posición del Top 3')));
        return;
      }
      if (_posicionRanking == 1) puntuacionFinal = 10.0;
      if (_posicionRanking == 2) puntuacionFinal = 5.0;
      if (_posicionRanking == 3) puntuacionFinal = 3.0;
    }

    setState(() => _enviando = true);
    try {
      await _votoService.enviarVotacionBulk(VotoBulkDTO(
        idVotacion: widget.idVotacion,
        idParticipante: 0,
        idUsuario: SessionManager.idUsuario ?? 0,
        votos: [
          VotoSimple(
            idProyecto: widget.idProyecto,
            puntuacion: puntuacionFinal,
            comentario: _comentarioController.text.isNotEmpty ? _comentarioController.text : null,
          )
        ],
      ));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('¡Evaluación enviada con éxito!'), backgroundColor: Color(0xFF10B981)));
        Navigator.pop(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: const Color(0xFFEF4444)));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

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
          'Evaluación de Proyecto',
          style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800, color: const Color(0xFF111827)),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // ─── Fondo Dinámico Consistente ──────────────
          _buildDynamicBackground(),

          SafeArea(
            child: _cargandoSesiones
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF2DD4BF), strokeWidth: 3))
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 800), // Limitamos ancho para legibilidad en Web
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(32),
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Breadcrumb + Título
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(colors: [Color(0xFF6366F1), Color(0xFF818CF8)]),
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.how_to_vote_rounded, color: Colors.white, size: 12),
                                      const SizedBox(width: 5),
                                      Text('Evaluación', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              widget.tituloProyecto,
                              style: GoogleFonts.inter(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF111827),
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Tarjeta de Descripción
                            _buildGlassCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF111827).withOpacity(0.05),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: const Icon(Icons.description_outlined, size: 18, color: Color(0xFF111827)),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        'Descripción del proyecto',
                                        style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700, color: const Color(0xFF111827)),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    widget.descripcionProyecto,
                                    style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF4B5563), height: 1.6),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Tarjeta de Puntuación
                            _buildGlassCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF2DD4BF).withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: const Icon(Icons.tune_rounded, size: 18, color: Color(0xFF0F766E)),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        _obtenerMecanicaActual() == 'RANKING'
                                            ? 'Selección de Podio'
                                            : _obtenerMecanicaActual() == 'MULTICRITERIO'
                                                ? 'Evaluación por Criterios'
                                                : 'Calificación',
                                        style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700, color: const Color(0xFF111827)),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),
                                  _buildMecanicaVotacion(_obtenerMecanicaActual()),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Tarjeta de Comentarios
                            _buildGlassCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEC4899).withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: const Icon(Icons.chat_bubble_outline_rounded, size: 18, color: Color(0xFFBE185D)),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        'Comentarios constructivos (Opcional)',
                                        style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700, color: const Color(0xFF111827)),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  TextFormField(
                                    controller: _comentarioController,
                                    maxLines: 4,
                                    style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF111827)),
                                    decoration: InputDecoration(
                                      hintText: 'Escribe un comentario para el equipo...',
                                      hintStyle: GoogleFonts.inter(color: const Color(0xFF9CA3AF)),
                                      filled: true,
                                      fillColor: Colors.white.withOpacity(0.7),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.white.withOpacity(0.8), width: 1.5)),
                                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF2DD4BF), width: 1.5)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Aviso de Anonimato
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.6),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.white, width: 1.5),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.shield_outlined, color: Color(0xFF111827), size: 20),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Votación anónima activada. Tu identidad y valoraciones son confidenciales.',
                                      style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: const Color(0xFF4B5563)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 32),

                            // Botón de Enviar
                            GestureDetector(
                              onTap: _enviando ? null : _enviarVoto,
                              child: Container(
                                width: double.infinity,
                                height: 56,
                                decoration: BoxDecoration(
                                  gradient: _enviando
                                      ? null
                                      : const LinearGradient(
                                          colors: [Color(0xFF6366F1), Color(0xFF818CF8)],
                                          begin: Alignment.topLeft, end: Alignment.bottomRight,
                                        ),
                                  color: _enviando ? const Color(0xFFE5E7EB) : null,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: _enviando ? null : [
                                    BoxShadow(color: const Color(0xFF6366F1).withOpacity(0.35), blurRadius: 16, offset: const Offset(0, 6)),
                                  ],
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    if (_enviando)
                                      const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(color: Color(0xFF9CA3AF), strokeWidth: 2.5))
                                    else
                                      const Icon(Icons.send_rounded, size: 18, color: Colors.white),
                                    const SizedBox(width: 10),
                                    Text(
                                      _enviando ? 'Enviando evaluación...' : 'Enviar Evaluación',
                                      style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: _enviando ? const Color(0xFF9CA3AF) : Colors.white),
                                    ),
                                  ],
                                ),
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
    );
  }

  // ─── Componentes Visuales Refinados ────────────────────────────────────────

  Widget _buildDynamicBackground() {
    return AnimatedBuilder(
      animation: _bgController,
      builder: (context, child) {
        return Stack(
          children: [
            Positioned(
              top: -50 + (_orb1Animation.value.dy * 100), right: -100 + (_orb1Animation.value.dx * 100),
              child: Container(
                width: 500, height: 500,
                decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF2DD4BF).withOpacity(0.12)),
              ),
            ),
            Positioned(
              bottom: -150 + (_orb2Animation.value.dy * 100), left: -50 + (_orb2Animation.value.dx * 100),
              child: Container(
                width: 450, height: 450,
                decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFEC4899).withOpacity(0.10)),
              ),
            ),
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
              child: Container(color: Colors.transparent),
            ),
          ],
        );
      },
    );
  }

  Widget _buildGlassCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.65), // Glassmorphism base
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.9), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2DD4BF).withOpacity(0.04),
            blurRadius: 30,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildMecanicaVotacion(String mecanica) {
    if (mecanica == 'REPARTO') return _buildSelectorReparto();
    if (mecanica == 'RANKING') return _buildSelectorRanking();
    if (mecanica == 'MULTICRITERIO') return _buildSelectorMulticriterio();
    return _buildSelectorNumerico();
  }

  Widget _buildSelectorNumerico() {
    // colores por rango de nota
    Color _noteColor(int nota, bool seleccionado) {
      if (!seleccionado) return Colors.white.withOpacity(0.8);
      if (nota <= 3) return const Color(0xFFEF4444);
      if (nota <= 6) return const Color(0xFFD97706);
      if (nota <= 8) return const Color(0xFF2DD4BF);
      return const Color(0xFF6366F1);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_puntuacionSeleccionada > 0) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              children: [
                const Icon(Icons.star_rounded, color: Color(0xFF6366F1), size: 16),
                const SizedBox(width: 6),
                Text('Nota seleccionada: ', style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF6B7280))),
                Text('$_puntuacionSeleccionada / 10', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w800, color: const Color(0xFF111827))),
              ],
            ),
          ),
        ],
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: List.generate(10, (index) {
            final int nota = index + 1;
            final bool seleccionado = _puntuacionSeleccionada == nota;
            final Color bg = _noteColor(nota, seleccionado);
            return GestureDetector(
              onTap: () => setState(() => _puntuacionSeleccionada = seleccionado ? 0 : nota),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: seleccionado ? bg : Colors.white,
                    width: 1.5,
                  ),
                  boxShadow: seleccionado
                      ? [BoxShadow(color: bg.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 4))]
                      : [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6, offset: const Offset(0, 2))],
                ),
                child: Center(
                  child: Text(
                    '$nota',
                    style: GoogleFonts.inter(
                      fontSize: 17,
                      fontWeight: seleccionado ? FontWeight.w800 : FontWeight.w600,
                      color: seleccionado ? Colors.white : const Color(0xFF4B5563),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildSelectorReparto() {
    double puntosMaximos = 100.0;
    final s = _sesionesVotacion.firstWhere((v) => v['id'] == widget.idVotacion, orElse: () => null);
    if (s != null && s['puntosMaximos'] != null) {
      puntosMaximos = (s['puntosMaximos'] as num).toDouble();
    }

    double restantes = puntosMaximos - _puntosGastadosAnteriormente - _puntosReparto;
    final bool sinPuntos = restantes < 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: sinPuntos ? const Color(0xFFFEF2F2).withOpacity(0.8) : Colors.white.withOpacity(0.8),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: sinPuntos ? const Color(0xFFFECACA) : Colors.white),
          ),
          child: Row(
            children: [
              Icon(
                sinPuntos ? Icons.warning_amber_rounded : Icons.account_balance_wallet_outlined,
                size: 18,
                color: sinPuntos ? const Color(0xFFEF4444) : const Color(0xFF0F766E),
              ),
              const SizedBox(width: 10),
              Text(
                'Puntos restantes: ${restantes.toInt()} / ${puntosMaximos.toInt()}',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: sinPuntos ? const Color(0xFFEF4444) : const Color(0xFF0F766E),
                ),
              ),
            ],
          ),
        ),
        if (_puntosGastadosAnteriormente > 0)
          Padding(
            padding: const EdgeInsets.only(top: 10, left: 4),
            child: Text(
              'Ya has gastado ${_puntosGastadosAnteriormente.toInt()} pts en otros proyectos.',
              style: GoogleFonts.inter(color: const Color(0xFF6B7280), fontSize: 13),
            ),
          ),
        const SizedBox(height: 20),
        TextFormField(
          controller: _repartoController,
          keyboardType: TextInputType.number,
          style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF111827)),
          decoration: InputDecoration(
            labelText: 'Puntos a asignar',
            labelStyle: GoogleFonts.inter(color: const Color(0xFF6B7280)),
            prefixIcon: const Icon(Icons.star_border_rounded, size: 20, color: Color(0xFF9CA3AF)),
            filled: true,
            fillColor: Colors.white.withOpacity(0.7),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.white.withOpacity(0.8), width: 1.5)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF2DD4BF), width: 1.5)),
          ),
          onChanged: (val) {
            setState(() => _puntosReparto = double.tryParse(val) ?? 0.0);
          },
        ),
      ],
    );
  }

  Widget _buildSelectorRanking() {
    final bool usado1 = _puntuacionesEmitidasRanking.contains(10.0);
    final bool usado2 = _puntuacionesEmitidasRanking.contains(5.0);
    final bool usado3 = _puntuacionesEmitidasRanking.contains(3.0);
    int restantes = 3 - _puntuacionesEmitidasRanking.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: restantes > 0 ? Colors.white.withOpacity(0.8) : const Color(0xFFF3F4F6).withOpacity(0.8),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white),
          ),
          child: Text(
            'Te quedan $restantes posiciones por asignar en el podio.',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: restantes > 0 ? const Color(0xFFD97706) : const Color(0xFF6B7280),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _podiumChip(1, '1er Lugar', '10 pts', Icons.looks_one_rounded, usado1, const Color(0xFFF59E0B)),
            _podiumChip(2, '2do Lugar', '5 pts', Icons.looks_two_rounded, usado2, const Color(0xFF64748B)),
            _podiumChip(3, '3er Lugar', '3 pts', Icons.looks_3_rounded, usado3, const Color(0xFF92400E)),
          ],
        ),
      ],
    );
  }

  Widget _podiumChip(int pos, String label, String pts, IconData icon, bool usado, Color color) {
    final bool seleccionado = _posicionRanking == pos;

    return GestureDetector(
      onTap: usado ? null : () => setState(() => _posicionRanking = seleccionado ? null : pos),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: usado
              ? const Color(0xFFF3F4F6).withOpacity(0.6)
              : seleccionado
                  ? color
                  : Colors.white.withOpacity(0.8),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: usado ? const Color(0xFFE5E7EB) : (seleccionado ? color : Colors.white),
            width: 1.5,
          ),
          boxShadow: seleccionado
              ? [BoxShadow(color: color.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))]
              : [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 24, color: usado ? const Color(0xFF9CA3AF) : (seleccionado ? Colors.white : color)),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  usado ? '$label (Usado)' : label,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: usado ? const Color(0xFF9CA3AF) : (seleccionado ? Colors.white : const Color(0xFF111827)),
                  ),
                ),
                Text(
                  pts,
                  style: GoogleFonts.inter(
                    fontSize: 12, 
                    fontWeight: FontWeight.w500,
                    color: usado ? const Color(0xFFD1D5DB) : (seleccionado ? Colors.white.withOpacity(0.9) : const Color(0xFF6B7280))
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectorMulticriterio() {
    if (_criteriosMulticriterio.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 20),
          child: CircularProgressIndicator(color: Color(0xFF2DD4BF), strokeWidth: 2),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.8),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white),
          ),
          child: Row(
            children: [
              const Icon(Icons.auto_graph_rounded, color: Color(0xFF8B5CF6), size: 18),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'El sistema calculará el promedio ponderado automáticamente.',
                  style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: const Color(0xFF6D28D9)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        ..._criteriosMulticriterio.map((c) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        c.nombre,
                        style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 15, color: const Color(0xFF111827)),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF111827),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        'Peso: ${c.peso.toStringAsFixed(0)}%',
                        style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF111827)),
                  decoration: InputDecoration(
                    hintText: 'Ej. ${(c.valorMax / 2).toStringAsFixed(0)}',
                    hintStyle: GoogleFonts.inter(color: const Color(0xFF9CA3AF)),
                    suffixText: '/ ${c.valorMax.toStringAsFixed(0)}',
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.7),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.white.withOpacity(0.8), width: 1.5)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF2DD4BF), width: 1.5)),
                  ),
                  onChanged: (val) {
                    final nota = double.tryParse(val);
                    setState(() {
                      if (nota != null) {
                        _notasMulticriterio[c.idCriterio] = nota;
                      } else {
                        _notasMulticriterio.remove(c.idCriterio);
                      }
                    });
                  },
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Text(
                    'Ingresa un valor entre ${c.valorMin.toStringAsFixed(0)} y ${c.valorMax.toStringAsFixed(0)}',
                    style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF6B7280)),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}