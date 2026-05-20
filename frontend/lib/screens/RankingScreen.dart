import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/RankingDTO.dart';
import '../models/VotacionDTO.dart';
import '../models/EventoDTO.dart';
import '../services/RankingService.dart';
import '../services/evento_service.dart';

class RankingScreen extends StatefulWidget {
  final int? idEvento;
  final String? nombreEvento;

  const RankingScreen({super.key, this.idEvento, this.nombreEvento});

  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> with TickerProviderStateMixin {
  final RankingService _rankingService = RankingService();
  final EventoService _eventoService = EventoService();

  late AnimationController _bgCtrl;
  late AnimationController _contentCtrl;
  late Animation<Offset> _contentSlide;

  List<EventoDTO> _eventos = [];
  bool _eventosLoaded = false;
  EventoDTO? _eventoSeleccionado;

  List<VotacionDTO> _votaciones = [];
  int? _votacionSeleccionada;
  String? _tipoRankingSeleccionado;
  Future<List<RankingDTO>>? _rankingFuture;
  int _tableKey = 0;

  @override
  void initState() {
    super.initState();
    _bgCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 6))
      ..repeat(reverse: true);
    _contentCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 480));
    _contentSlide = Tween<Offset>(begin: const Offset(0.35, 0), end: Offset.zero)
        .animate(CurvedAnimation(parent: _contentCtrl, curve: Curves.easeOutCubic));
    _contentCtrl.forward();
    _cargarEventos();
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  void _cargarEventos() async {
    try {
      final todos = await _eventoService.obtenerTodos();
      if (!mounted) return;
      final misEventos = todos.where((e) {
        final rol = (e.rolUsuario ?? '').toUpperCase();
        return rol != 'NO_INSCRITO';
      }).toList();

      EventoDTO? preseleccion;
      if (widget.idEvento != null && misEventos.isNotEmpty) {
        try {
          preseleccion = misEventos.firstWhere((e) => e.id == widget.idEvento);
        } catch (_) {
          preseleccion = misEventos.first;
        }
      }

      setState(() {
        _eventos = misEventos;
        _eventosLoaded = true;
        if (preseleccion != null) _eventoSeleccionado = preseleccion;
      });
      if (preseleccion != null) _cargarVotaciones(preseleccion.id);
    } catch (e) {
      if (mounted) setState(() => _eventosLoaded = true);
    }
  }

  void _cargarVotaciones(int idEvento) async {
    setState(() {
      _votaciones = [];
      _votacionSeleccionada = null;
      _tipoRankingSeleccionado = null;
      _rankingFuture = null;
    });
    try {
      final votaciones = await _rankingService.obtenerVotacionesPorEvento(idEvento);
      if (!mounted) return;
      setState(() {
        _votaciones = votaciones.cast<VotacionDTO>();
        if (_votaciones.isNotEmpty) {
          final first = _votaciones.first;
          _votacionSeleccionada = first.id;
          _tipoRankingSeleccionado = first.votacionPopular ? 'POPULAR' : 'EXPERTA';
          _rankingFuture = _rankingService.obtenerRanking(_votacionSeleccionada!, _tipoRankingSeleccionado!);
          _tableKey++;
        }
      });
    } catch (e) {
      debugPrint('Error cargando votaciones: $e');
    }
  }

  void _alSeleccionarVotacion(int id) {
    final v = _votaciones.firstWhere((v) => v.id == id, orElse: () => _votaciones.first);
    final tipo = v.votacionPopular ? 'POPULAR' : 'EXPERTA';
    setState(() {
      _votacionSeleccionada = id;
      _tipoRankingSeleccionado = tipo;
      _rankingFuture = _rankingService.obtenerRanking(id, tipo);
      _tableKey++;
    });
  }

  void _alSeleccionarTipo(String tipo) {
    if (_votacionSeleccionada == null) return;
    setState(() {
      _tipoRankingSeleccionado = tipo;
      _rankingFuture = _rankingService.obtenerRanking(_votacionSeleccionada!, tipo);
      _tableKey++;
    });
  }

  // ─── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1C0800),
      body: Row(
        children: [
          _buildSidebar(),
          Expanded(
            child: SlideTransition(
              position: _contentSlide,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildBackground(),
                  SafeArea(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(),
                        _buildEventDropdown(),
                        if (_votaciones.isNotEmpty) _buildVotacionPills(),
                        Expanded(child: _buildTableArea()),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Sidebar ────────────────────────────────────────────────────────────────

  Widget _buildSidebar() {
    return SafeArea(
      child: Container(
        width: 80,
        margin: const EdgeInsets.fromLTRB(14, 14, 6, 14),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.38),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.09), width: 1),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.35), blurRadius: 24),
          ],
        ),
        child: Column(
          children: [
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFB300), Color(0xFFFF5F00)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(color: const Color(0xFFFF8C00).withOpacity(0.45), blurRadius: 12),
                ],
              ),
              child: const Icon(Icons.emoji_events_rounded, color: Colors.white, size: 20),
            ),
            const SizedBox(height: 26),
            Tooltip(
              message: 'Volver al inicio',
              preferBelow: false,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.07),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.home_rounded, color: Colors.white54, size: 20),
                ),
              ),
            ),
            const Spacer(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // ─── Background ─────────────────────────────────────────────────────────────

  Widget _buildBackground() {
    return AnimatedBuilder(
      animation: _bgCtrl,
      builder: (_, __) {
        final t = _bgCtrl.value;
        return Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(-1 + t * 0.9, -0.9 + t * 0.5),
                  end: Alignment(1 - t * 0.6, 1 - t * 0.6),
                  colors: const [
                    Color(0xFF2D1000),
                    Color(0xFF3D1800),
                    Color(0xFF1C0800),
                    Color(0xFF2A0E00),
                  ],
                ),
              ),
            ),
            Positioned(
              top: -90 + math.sin(t * 2 * math.pi) * 32,
              right: -50 + math.cos(t * 2 * math.pi) * 22,
              child: Container(
                width: 340, height: 340,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFF8C00).withOpacity(0.13),
                ),
              ),
            ),
            Positioned(
              bottom: -60 + math.cos(t * 2 * math.pi) * 26,
              left: 40 + math.sin(t * 2 * math.pi + 1.1) * 22,
              child: Container(
                width: 290, height: 290,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFFD000).withOpacity(0.07),
                ),
              ),
            ),
            Positioned(
              top: 190 + math.cos(t * 2 * math.pi + 2.1) * 20,
              right: 90 + math.sin(t * 2 * math.pi + 2.1) * 16,
              child: Container(
                width: 210, height: 210,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFF3D00).withOpacity(0.09),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ─── Header ─────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 0),
      child: Text(
        'Rankings',
        style: GoogleFonts.inter(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white),
      ),
    );
  }

  // ─── Event dropdown ─────────────────────────────────────────────────────────

  Widget _buildEventDropdown() {
    if (!_eventosLoaded) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(22, 14, 22, 0),
        child: SizedBox(
          width: 16, height: 16,
          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFFFB300)),
        ),
      );
    }
    if (_eventos.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
        child: Text('Sin eventos disponibles', style: GoogleFonts.inter(fontSize: 13, color: Colors.white38)),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
      child: PopupMenuButton<EventoDTO>(
        onSelected: (evento) {
          setState(() => _eventoSeleccionado = evento);
          _cargarVotaciones(evento.id);
        },
        color: const Color(0xFF2A1000),
        elevation: 10,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        itemBuilder: (_) => _eventos.map((e) {
          final isSelected = e.id == _eventoSeleccionado?.id;
          return PopupMenuItem<EventoDTO>(
            value: e,
            child: Row(
              children: [
                SizedBox(
                  width: 18,
                  child: isSelected
                      ? const Icon(Icons.check_rounded, size: 14, color: Color(0xFFFFB300))
                      : null,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    e.nombre,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? const Color(0xFFFFB300) : Colors.white70,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.12)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.event_rounded, color: Color(0xFFFFB300), size: 15),
              const SizedBox(width: 8),
              Text(
                _eventoSeleccionado?.nombre ?? 'Seleccionar evento',
                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white70),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.expand_more_rounded, color: Colors.white38, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Votacion pills ─────────────────────────────────────────────────────────

  Widget _buildVotacionPills() {
    final VotacionDTO? votActiva = _votacionSeleccionada != null
        ? _votaciones.firstWhere((v) => v.id == _votacionSeleccionada, orElse: () => _votaciones.first)
        : null;
    final bool hasBothTypes = votActiva != null && votActiva.votacionPopular && votActiva.votacionExperta;

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            ..._votaciones.map((v) {
              final isSelected = v.id == _votacionSeleccionada;
              return GestureDetector(
                onTap: () => _alSeleccionarVotacion(v.id),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFFF8C00) : Colors.white.withOpacity(0.07),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(
                      color: isSelected ? const Color(0xFFFFB300) : Colors.white.withOpacity(0.1),
                    ),
                  ),
                  child: Text(
                    v.nombre,
                    style: GoogleFonts.inter(
                      fontSize: 12, fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : Colors.white54,
                    ),
                  ),
                ),
              );
            }),
            if (hasBothTypes) ...[
              Container(
                height: 18, width: 1,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                color: Colors.white.withOpacity(0.15),
              ),
              _tipoBtn('POPULAR', 'Público'),
              _tipoBtn('EXPERTA', 'Jurado'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _tipoBtn(String value, String label) {
    final isSelected = _tipoRankingSeleccionado == value;
    return GestureDetector(
      onTap: () => _alSeleccionarTipo(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white.withOpacity(0.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: isSelected ? Colors.white30 : Colors.white12),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11, fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : Colors.white38,
          ),
        ),
      ),
    );
  }

  // ─── Table area ─────────────────────────────────────────────────────────────

  Widget _buildTableArea() {
    if (_eventoSeleccionado == null && _eventosLoaded) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events_rounded, color: Color(0xFFFFB300), size: 52),
            const SizedBox(height: 20),
            Text(
              'Tabla de clasificación',
              style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              'Selecciona un evento para ver sus rankings',
              style: GoogleFonts.inter(fontSize: 13, color: Colors.white38),
            ),
          ],
        ),
      );
    }

    if (_rankingFuture == null) {
      return Center(
        child: Text(
          'Elige una categoría',
          style: GoogleFonts.inter(color: Colors.white24, fontSize: 13),
        ),
      );
    }

    return FutureBuilder<List<RankingDTO>>(
      key: ValueKey(_tableKey),
      future: _rankingFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFFFFB300), strokeWidth: 2),
          );
        }
        if (snapshot.hasError) {
          return Center(
            child: Text('Error al cargar el ranking', style: GoogleFonts.inter(color: Colors.white38)),
          );
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.leaderboard_rounded, color: Colors.white12, size: 44),
                const SizedBox(height: 12),
                Text('Sin datos aún', style: GoogleFonts.inter(color: Colors.white38, fontSize: 14)),
              ],
            ),
          );
        }

        final votacion = _votaciones.firstWhere(
          (v) => v.id == _votacionSeleccionada,
          orElse: () => VotacionDTO(
            id: 0, nombre: '', votacionPopular: false,
            votacionExperta: false, tipoMecanica: '',
          ),
        );

        return _RankingTable(
          ranking: snapshot.data!,
          votacion: votacion,
          filtro: _tipoRankingSeleccionado,
        );
      },
    );
  }
}

// ─── Animated Ranking Table ──────────────────────────────────────────────────

class _RankingTable extends StatefulWidget {
  final List<RankingDTO> ranking;
  final VotacionDTO votacion;
  final String? filtro;

  const _RankingTable({
    required this.ranking,
    required this.votacion,
    this.filtro,
  });

  @override
  State<_RankingTable> createState() => _RankingTableState();
}

class _RankingTableState extends State<_RankingTable> with TickerProviderStateMixin {
  late List<AnimationController> _rowCtrl;
  late List<Animation<Offset>> _rowSlide;
  late List<Animation<double>> _rowFade;

  @override
  void initState() {
    super.initState();
    _rowCtrl = List.generate(
      widget.ranking.length,
      (_) => AnimationController(vsync: this, duration: const Duration(milliseconds: 360)),
    );
    _rowSlide = _rowCtrl.map((c) => Tween<Offset>(
      begin: const Offset(1.3, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: c, curve: Curves.easeOutCubic))).toList();
    _rowFade = _rowCtrl.map((c) => Tween<double>(
      begin: 0.0, end: 1.0,
    ).animate(CurvedAnimation(parent: c, curve: Curves.easeOut))).toList();

    for (int i = 0; i < _rowCtrl.length; i++) {
      Future.delayed(Duration(milliseconds: 55 * i), () {
        if (mounted) { _rowCtrl[i].forward(); }
      });
    }
  }

  @override
  void dispose() {
    for (final c in _rowCtrl) c.dispose();
    super.dispose();
  }

  Color _posColor(int i) {
    if (i == 0) return const Color(0xFFD97706);
    if (i == 1) return const Color(0xFFB0B7BF);
    if (i == 2) return const Color(0xFFCD7F32);
    return Colors.white38;
  }

  String _score(RankingDTO entry, int i, double total) {
    final mecanica = widget.votacion.tipoMecanica.toUpperCase();
    if (mecanica == 'RANKING') return '${i + 1}°';
    if (mecanica == 'REPARTO') return '${entry.puntuacionTotal.toStringAsFixed(0)} pts';
    return '${entry.puntuacionTotal.toStringAsFixed(1).replaceAll('.0', '')} pts';
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.ranking.fold(0.0, (s, e) => s + e.puntuacionTotal);

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.06),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.12)),
            ),
            child: Column(
              children: [
                // Header row
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    border: Border(
                      bottom: BorderSide(color: Colors.white.withOpacity(0.08)),
                    ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 40,
                        child: Text(
                          '#',
                          style: GoogleFonts.inter(
                            fontSize: 11, fontWeight: FontWeight.w700,
                            color: Colors.white30, letterSpacing: 1.4,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'PROYECTO',
                          style: GoogleFonts.inter(
                            fontSize: 11, fontWeight: FontWeight.w700,
                            color: Colors.white30, letterSpacing: 1.4,
                          ),
                        ),
                      ),
                      Text(
                        'PUNTOS',
                        style: GoogleFonts.inter(
                          fontSize: 11, fontWeight: FontWeight.w700,
                          color: Colors.white30, letterSpacing: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                // Data rows
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.only(bottom: 12),
                    itemCount: widget.ranking.length,
                    separatorBuilder: (_, __) =>
                        Divider(height: 1, color: Colors.white.withOpacity(0.05)),
                    itemBuilder: (_, i) {
                      final entry = widget.ranking[i];
                      final color = _posColor(i);
                      final score = _score(entry, i, total);
                      final isTop3 = i < 3;

                      return SlideTransition(
                        position: _rowSlide[i],
                        child: FadeTransition(
                          opacity: _rowFade[i],
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
                            color: isTop3 ? color.withOpacity(0.06) : Colors.transparent,
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 40,
                                  child: Container(
                                    width: 28, height: 28,
                                    decoration: BoxDecoration(
                                      color: color.withOpacity(isTop3 ? 0.22 : 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Center(
                                      child: Text(
                                        '${i + 1}',
                                        style: GoogleFonts.inter(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: color,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    entry.tituloProyecto,
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: isTop3 ? FontWeight.w700 : FontWeight.w400,
                                      color: isTop3 ? Colors.white : Colors.white60,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Text(
                                  score,
                                  style: GoogleFonts.inter(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: color,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
