import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/VotacionDTO.dart';
import '../models/ProgresoVotacionDTO.dart';
import '../services/RankingService.dart';

class PanelProgresoScreen extends StatefulWidget {
  final int idEvento;
  final String nombreEvento;

  const PanelProgresoScreen({
    super.key,
    required this.idEvento,
    required this.nombreEvento,
  });

  @override
  State<PanelProgresoScreen> createState() => _PanelProgresoScreenState();
}

class _PanelProgresoScreenState extends State<PanelProgresoScreen>
    with TickerProviderStateMixin {
  final RankingService _rankingService = RankingService();

  bool _isLoadingCategorias = true;
  bool _isLoadingProgreso = false;

  List<VotacionDTO> _votaciones = [];
  VotacionDTO? _votacionSeleccionada;
  ProgresoVotacionDTO? _progresoActual;
  bool _verRankingExperto = false;

  late AnimationController _bgController;
  late Animation<Offset> _orb1Animation;
  late Animation<Offset> _orb2Animation;

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
        vsync: this, duration: const Duration(seconds: 12))
      ..repeat(reverse: true);
    _orb1Animation =
        Tween<Offset>(begin: const Offset(-0.1, -0.2), end: const Offset(0.2, 0.3))
            .animate(CurvedAnimation(parent: _bgController, curve: Curves.easeInOutSine));
    _orb2Animation =
        Tween<Offset>(begin: const Offset(0.2, 0.2), end: const Offset(-0.3, -0.1))
            .animate(CurvedAnimation(parent: _bgController, curve: Curves.easeInOutSine));
    _cargarVotaciones();
  }

  @override
  void dispose() {
    _bgController.dispose();
    super.dispose();
  }

  Future<void> _cargarVotaciones() async {
    try {
      final votaciones =
          await _rankingService.obtenerVotacionesPorEvento(widget.idEvento);
      setState(() {
        _votaciones = votaciones.cast<VotacionDTO>();
        _isLoadingCategorias = false;
        if (_votaciones.isNotEmpty) {
          _votacionSeleccionada = _votaciones.first;
          _cargarProgreso(_votacionSeleccionada!);
        }
      });
    } catch (e) {
      setState(() => _isLoadingCategorias = false);
      debugPrint('Error cargando votaciones: $e');
    }
  }

  Future<void> _cargarProgreso(VotacionDTO votacion) async {
    setState(() => _isLoadingProgreso = true);
    try {
      final progreso =
          await _rankingService.obtenerProgresoVotacion(votacion.id);
      setState(() {
        _progresoActual = progreso;
        _verRankingExperto = progreso.esExperta && !progreso.esPopular;
        if (progreso.esExperta && progreso.esPopular) _verRankingExperto = false;
      });
    } catch (e) {
      debugPrint('Error cargando progreso: $e');
    } finally {
      setState(() => _isLoadingProgreso = false);
    }
  }

  String _formatearMetrica(double valor, String mecanica) {
    final mecA = mecanica.toUpperCase();
    if (mecA.contains('MULTICRITERIO') || mecA.contains('PUNTUACION'))
      return '${valor.toStringAsFixed(2)} / 10';
    if (mecA.contains('REPARTO') || mecA.contains('PUNTOS'))
      return '${valor.toInt()} pts';
    if (mecA.contains('RANKING') || mecA.contains('POSICION'))
      return '${valor.toInt()} pts pond.';
    return '${valor.toStringAsFixed(2)} pts';
  }

  double _obtenerMaximoRanking(List<ItemProgresoDTO> ranking) {
    if (_progresoActual == null || ranking.isEmpty) return 1.0;
    final mecA = _progresoActual!.mecanica.toUpperCase();
    if (mecA.contains('MULTICRITERIO') || mecA.contains('PUNTUACION'))
      return 10.0;
    final max = ranking.map((e) => e.valor).reduce((a, b) => a > b ? a : b);
    return max == 0 ? 1.0 : max * 1.1;
  }

  Color _getColorEstado(String estado) {
    switch (estado.toUpperCase()) {
      case 'ACTIVA':    return const Color(0xFF059669);
      case 'PAUSADA':   return const Color(0xFFD97706);
      case 'FINALIZADA':return const Color(0xFFEF4444);
      default:          return const Color(0xFF6B7280);
    }
  }

  Color _getBgEstado(String estado) {
    switch (estado.toUpperCase()) {
      case 'ACTIVA':    return const Color(0xFFECFDF5);
      case 'PAUSADA':   return const Color(0xFFFFFBEB);
      case 'FINALIZADA':return const Color(0xFFFEF2F2);
      default:          return const Color(0xFFF3F4F6);
    }
  }

  BoxDecoration get _glassCard => BoxDecoration(
        color: Colors.white.withOpacity(0.65),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      );

  // ─── Build ────────────────────────────────────────────────────────────────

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
                border: const Border(
                    bottom: BorderSide(color: Colors.white, width: 1.5)),
              ),
            ),
          ),
        ),
        leadingWidth: 80,
        leading: Padding(
          padding: const EdgeInsets.only(left: 24.0, top: 8, bottom: 8),
          child: InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: const Color(0xFFE5E7EB), width: 1.5),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2))
                ],
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  size: 16, color: Color(0xFF111827)),
            ),
          ),
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Panel de Progreso',
                style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF111827))),
            Text(widget.nombreEvento,
                style: GoogleFonts.inter(
                    fontSize: 11, color: const Color(0xFF6B7280))),
          ],
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          _buildDynamicBackground(),
          if (_isLoadingCategorias)
            const Center(
                child: CircularProgressIndicator(
                    color: Color(0xFF6366F1), strokeWidth: 2))
          else
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 24, 32, 32),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ── Panel Izquierdo ───────────────────────────
                    SizedBox(
                      width: 292,
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildCategoryCard(),
                            if (_progresoActual != null) ...[
                              const SizedBox(height: 20),
                              _buildIndicatorsCard(),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),

                    // ── Panel Derecho ─────────────────────────────
                    Expanded(
                      child: _isLoadingProgreso
                          ? const Center(
                              child: CircularProgressIndicator(
                                  color: Color(0xFF6366F1), strokeWidth: 2))
                          : _progresoActual == null
                              ? _buildEmptyState()
                              : _buildRankingPanel(),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ─── Background animado ───────────────────────────────────────────────────

  Widget _buildDynamicBackground() {
    return AnimatedBuilder(
      animation: _bgController,
      builder: (context, child) {
        return Stack(
          children: [
            Positioned(
              top: -80 + (_orb1Animation.value.dy * 80),
              right: -80 + (_orb1Animation.value.dx * 80),
              child: Container(
                width: 520,
                height: 520,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF6366F1).withOpacity(0.07),
                ),
              ),
            ),
            Positioned(
              bottom: -100 + (_orb2Animation.value.dy * 80),
              left: -60 + (_orb2Animation.value.dx * 80),
              child: Container(
                width: 440,
                height: 440,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF2DD4BF).withOpacity(0.08),
                ),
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

  // ─── Categorías ───────────────────────────────────────────────────────────

  Widget _buildCategoryCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _glassCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.ballot_outlined,
                    size: 16, color: Color(0xFF6366F1)),
              ),
              const SizedBox(width: 10),
              Text('Categorías',
                  style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF111827))),
            ],
          ),
          const SizedBox(height: 14),
          if (_votaciones.isEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFECACA))),
              child: Text('No hay categorías configuradas.',
                  style: GoogleFonts.inter(
                      fontSize: 13, color: const Color(0xFFDC2626))),
            )
          else
            Column(
              children: _votaciones.map((v) {
                final isSelected = v == _votacionSeleccionada;
                return GestureDetector(
                  onTap: () {
                    setState(() => _votacionSeleccionada = v);
                    _cargarProgreso(v);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF6366F1)
                          : Colors.white.withOpacity(0.8),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF6366F1)
                            : const Color(0xFFE5E7EB),
                        width: 1.5,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color:
                                    const Color(0xFF6366F1).withOpacity(0.25),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              )
                            ]
                          : [],
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isSelected
                              ? Icons.check_circle_rounded
                              : Icons.circle_outlined,
                          size: 15,
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF9CA3AF),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            v.nombre,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? Colors.white
                                  : const Color(0xFF374151),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  // ─── Indicadores ─────────────────────────────────────────────────────────

  Widget _buildIndicatorsCard() {
    final estado = _progresoActual!.estado;
    final fechaCierre = _progresoActual!.fechaCierre;
    final total = _progresoActual!.participacionTotal;
    final esPop = _progresoActual!.esPopular;
    final esExp = _progresoActual!.esExperta;

    String tipoVotacion = 'Desconocido';
    if (esPop && esExp) tipoVotacion = 'Mixta';
    else if (esPop) tipoVotacion = 'Público';
    else if (esExp) tipoVotacion = 'Jurado';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _glassCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: const Color(0xFFF5F3FF),
                    borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.analytics_outlined,
                    size: 16, color: Color(0xFF8B5CF6)),
              ),
              const SizedBox(width: 10),
              Text('Indicadores',
                  style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF111827))),
            ],
          ),
          const SizedBox(height: 16),
          _indicatorRow(Icons.radio_button_checked_rounded, 'Estado', estado,
              _getColorEstado(estado), _getBgEstado(estado)),
          const SizedBox(height: 12),
          _indicatorRow(
            Icons.schedule_rounded,
            'Cierre',
            fechaCierre != null
                ? DateFormat('dd/MM HH:mm').format(fechaCierre)
                : 'Sin cierre',
            const Color(0xFF6366F1),
            const Color(0xFFEEF2FF),
          ),
          const SizedBox(height: 12),
          _indicatorRow(Icons.how_to_vote_rounded, 'Participación', '$total votos',
              const Color(0xFF8B5CF6), const Color(0xFFF5F3FF)),
          const SizedBox(height: 12),
          _indicatorRow(Icons.groups_rounded, 'Tipo', tipoVotacion,
              const Color(0xFF0EA5E9), const Color(0xFFEFF6FF)),
        ],
      ),
    );
  }

  Widget _indicatorRow(IconData icon, String label, String value,
      Color color, Color bgColor) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: bgColor, borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 14, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: GoogleFonts.inter(
                      fontSize: 11,
                      color: const Color(0xFF9CA3AF),
                      fontWeight: FontWeight.w500)),
              Text(value,
                  style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: color),
                  overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ],
    );
  }

  // ─── Estado vacío ─────────────────────────────────────────────────────────

  Widget _buildEmptyState() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(48),
        decoration: _glassCard,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(20)),
              child: const Icon(Icons.bar_chart_rounded,
                  size: 40, color: Color(0xFF6366F1)),
            ),
            const SizedBox(height: 24),
            Text('Selecciona una categoría',
                style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF111827))),
            const SizedBox(height: 8),
            Text('para ver el progreso de la votación',
                style: GoogleFonts.inter(
                    fontSize: 14, color: const Color(0xFF9CA3AF))),
          ],
        ),
      ),
    );
  }

  // ─── Panel Ranking ────────────────────────────────────────────────────────

  Widget _buildRankingPanel() {
    final mixta =
        _progresoActual!.esPopular && _progresoActual!.esExperta;
    final currentList = _verRankingExperto
        ? _progresoActual!.rankingExperto
        : _progresoActual!.rankingPopular;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
          decoration: _glassCard,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.emoji_events_rounded,
                        size: 18, color: Color(0xFFD97706)),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Ranking Provisional',
                          style: GoogleFonts.inter(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF111827))),
                      Text('Actualizado en tiempo real',
                          style: GoogleFonts.inter(
                              fontSize: 12,
                              color: const Color(0xFF9CA3AF))),
                    ],
                  ),
                ],
              ),
              if (mixta)
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                      color: const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(100)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _tabButton('Popular', !_verRankingExperto),
                      _tabButton('Experto', _verRankingExperto),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Lista (scrollable)
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: _buildRankingList(currentList),
          ),
        ),
      ],
    );
  }

  Widget _tabButton(String title, bool isSelected) {
    return GestureDetector(
      onTap: () =>
          setState(() => _verRankingExperto = title == 'Experto'),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(100),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                      color:
                          const Color(0xFF6366F1).withOpacity(0.10),
                      blurRadius: 6,
                      offset: const Offset(0, 2))
                ]
              : [],
        ),
        child: Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isSelected
                ? const Color(0xFF6366F1)
                : const Color(0xFF6B7280),
          ),
        ),
      ),
    );
  }

  // ─── Lista ranking ────────────────────────────────────────────────────────

  Widget _buildRankingList(List<ItemProgresoDTO> ranking) {
    if (ranking.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(48),
        decoration: _glassCard,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.hourglass_empty_rounded,
                size: 36, color: Color(0xFFD1D5DB)),
            const SizedBox(height: 16),
            Text('Aún no hay votos para mostrar',
                style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF9CA3AF))),
          ],
        ),
      );
    }

    final maxValor = _obtenerMaximoRanking(ranking);

    return Container(
      decoration: _glassCard,
      clipBehavior: Clip.antiAlias,
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: ranking.length,
        separatorBuilder: (_, __) =>
            const Divider(height: 1, color: Color(0xFFF3F4F6)),
        itemBuilder: (context, index) {
          final item = ranking[index];
          final porcentaje =
              (item.valor / maxValor).clamp(0.0, 1.0);
          final isTop3 = index < 3;
          final isFirst = index == 0;

          final List<Color> medalColors = [
            const Color(0xFFD97706),
            const Color(0xFF6B7280),
            const Color(0xFF92400E),
          ];
          final List<Color> medalBgs = [
            const Color(0xFFFFFBEB),
            const Color(0xFFF3F4F6),
            const Color(0xFFFEF3C7),
          ];
          final List<String> medals = ['🥇', '🥈', '🥉'];

          final rowContent = Container(
            color: isFirst
                ? const Color(0xFFFFFBEB).withOpacity(0.40)
                : Colors.transparent,
            padding: const EdgeInsets.symmetric(
                horizontal: 24, vertical: 16),
            child: Row(
              children: [
                // Badge posición
                Container(
                  width: isTop3 ? 38 : 32,
                  height: isTop3 ? 38 : 32,
                  decoration: BoxDecoration(
                    color: isTop3
                        ? medalBgs[index]
                        : const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(10),
                    border: isFirst
                        ? Border.all(
                            color: const Color(0xFFD97706)
                                .withOpacity(0.40),
                            width: 1.5)
                        : null,
                    boxShadow: isFirst
                        ? [
                            BoxShadow(
                                color: const Color(0xFFD97706)
                                    .withOpacity(0.20),
                                blurRadius: 8,
                                offset: const Offset(0, 2))
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: isTop3
                      ? Text(medals[index],
                          style: TextStyle(
                              fontSize: isFirst ? 20 : 16))
                      : Text('${index + 1}',
                          style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF9CA3AF))),
                ),
                const SizedBox(width: 16),

                // Nombre
                Expanded(
                  flex: 5,
                  child: Text(
                    item.nombreProyecto,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: isFirst
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isFirst
                          ? const Color(0xFF111827)
                          : const Color(0xFF374151),
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // Barra
                Expanded(
                  flex: 4,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      Container(
                        height: 6,
                        decoration: BoxDecoration(
                            color: const Color(0xFFF3F4F6),
                            borderRadius:
                                BorderRadius.circular(100)),
                      ),
                      LayoutBuilder(
                        builder: (context, constraints) =>
                            AnimatedContainer(
                          duration:
                              const Duration(milliseconds: 900),
                          curve: Curves.easeOutCubic,
                          height: 6,
                          width: constraints.maxWidth * porcentaje,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: isFirst
                                  ? [
                                      const Color(0xFFD97706),
                                      const Color(0xFFF59E0B),
                                    ]
                                  : [
                                      const Color(0xFF818CF8),
                                      const Color(0xFF6366F1),
                                    ],
                            ),
                            borderRadius:
                                BorderRadius.circular(100),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),

                // Puntuación
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isTop3
                        ? medalBgs[index]
                        : const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(
                      color: isFirst
                          ? const Color(0xFFD97706).withOpacity(0.40)
                          : const Color(0xFFE5E7EB),
                    ),
                  ),
                  child: Text(
                    _formatearMetrica(
                        item.valor, _progresoActual!.mecanica),
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: isTop3
                          ? medalColors[index]
                          : const Color(0xFF6B7280),
                    ),
                  ),
                ),
              ],
            ),
          );

          if (isTop3) {
            final delay = Duration(milliseconds: index * 130);
            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration:
                  Duration(milliseconds: 550 + index * 80),
              curve: Curves.easeOutBack,
              builder: (context, value, child) =>
                  Transform.translate(
                offset: Offset(0, 18 * (1 - value)),
                child: Opacity(
                    opacity: value.clamp(0.0, 1.0),
                    child: child),
              ),
              child: FutureBuilder(
                future: Future.delayed(delay),
                builder: (_, snap) =>
                    snap.connectionState == ConnectionState.done
                        ? rowContent
                        : const SizedBox(height: 70),
              ),
            );
          }
          return rowContent;
        },
      ),
    );
  }
}
