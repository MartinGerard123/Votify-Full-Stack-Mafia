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

class _PanelProgresoScreenState extends State<PanelProgresoScreen> {
  final RankingService _rankingService = RankingService();

  bool _isLoadingCategorias = true;
  bool _isLoadingProgreso = false;

  List<VotacionDTO> _votaciones = [];
  VotacionDTO? _votacionSeleccionada;
  ProgresoVotacionDTO? _progresoActual;
  bool _verRankingExperto = false;

  @override
  void initState() {
    super.initState();
    _cargarVotaciones();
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
      final progreso = await _rankingService.obtenerProgresoVotacion(votacion.id);
      setState(() {
        _progresoActual = progreso;
        _verRankingExperto = progreso.esExperta && !progreso.esPopular;
        if (progreso.esExperta && progreso.esPopular) {
          _verRankingExperto = false;
        }
      });
    } catch (e) {
      debugPrint('Error cargando progreso: $e');
    } finally {
      setState(() => _isLoadingProgreso = false);
    }
  }

  String _formatearMetrica(double valor, String mecanica) {
    final mecA = mecanica.toUpperCase();
    if (mecA.contains('MULTICRITERIO') || mecA.contains('PUNTUACION')) {
      return '${valor.toStringAsFixed(2)} / 10';
    } else if (mecA.contains('REPARTO') || mecA.contains('PUNTOS')) {
      return '${valor.toInt()} pts';
    } else if (mecA.contains('RANKING') || mecA.contains('POSICION')) {
      return '${valor.toInt()} pts pond.';
    }
    return '${valor.toStringAsFixed(2)} pts';
  }

  double _obtenerMaximoRanking(List<ItemProgresoDTO> ranking) {
    if (_progresoActual == null || ranking.isEmpty) return 1.0;
    final mecA = _progresoActual!.mecanica.toUpperCase();
    if (mecA.contains('MULTICRITERIO') || mecA.contains('PUNTUACION')) {
      return 10.0;
    }
    double max =
        ranking.map((e) => e.valor).reduce((a, b) => a > b ? a : b);
    return max == 0 ? 1.0 : max * 1.1;
  }

  Color _getColorEstado(String estado) {
    switch (estado.toUpperCase()) {
      case 'ACTIVA': return const Color(0xFF059669);
      case 'PAUSADA': return const Color(0xFFD97706);
      case 'FINALIZADA': return const Color(0xFFEF4444);
      default: return const Color(0xFF6B7280);
    }
  }

  Color _getBgEstado(String estado) {
    switch (estado.toUpperCase()) {
      case 'ACTIVA': return const Color(0xFFECFDF5);
      case 'PAUSADA': return const Color(0xFFFFFBEB);
      case 'FINALIZADA': return const Color(0xFFFEF2F2);
      default: return const Color(0xFFF3F4F6);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F4FB),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xCCFFFFFF),
                border: Border(bottom: BorderSide(color: Color(0xFFE8EBF5))),
              ),
            ),
          ),
        ),
        leading: InkWell(
          onTap: () => Navigator.pop(context),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFEEF2FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.chevron_left_rounded,
                size: 22, color: Color(0xFF6366F1)),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Panel de Progreso',
                style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF111827))),
            Text(widget.nombreEvento,
                style: GoogleFonts.inter(
                    fontSize: 11, color: const Color(0xFF6B7280))),
          ],
        ),
      ),
      body: Stack(
        children: [
          // Background decoration blobs
          Positioned(
            top: -80, right: -80,
            child: Container(
              width: 320, height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF6366F1).withOpacity(0.05),
              ),
            ),
          ),
          Positioned(
            bottom: 40, left: -60,
            child: Container(
              width: 260, height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF8B5CF6).withOpacity(0.04),
              ),
            ),
          ),
          Positioned(
            top: 300, right: -40,
            child: Container(
              width: 180, height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF059669).withOpacity(0.03),
              ),
            ),
          ),
          // Body
          if (_isLoadingCategorias)
            const Center(
              child: CircularProgressIndicator(
                  color: Color(0xFF6366F1), strokeWidth: 2),
            )
          else
            SafeArea(
              child: Column(
                children: [
                  _buildCategorySelector(),
                  Expanded(
                    child: _isLoadingProgreso
                        ? const Center(
                            child: CircularProgressIndicator(
                                color: Color(0xFF6366F1), strokeWidth: 2),
                          )
                        : _progresoActual == null
                            ? Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(18),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEEF2FF),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: const Icon(
                                          Icons.bar_chart_rounded,
                                          size: 36,
                                          color: Color(0xFF6366F1)),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Selecciona una categoría',
                                      style: GoogleFonts.inter(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: const Color(0xFF374151)),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'para ver el progreso de la votación',
                                      style: GoogleFonts.inter(
                                          fontSize: 13,
                                          color: const Color(0xFF9CA3AF)),
                                    ),
                                  ],
                                ),
                              )
                            : SingleChildScrollView(
                                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _buildGlobalIndicators(),
                                    const SizedBox(height: 20),
                                    _buildRankingSection(),
                                  ],
                                ),
                              ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCategorySelector() {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.80),
            border:
                const Border(bottom: BorderSide(color: Color(0xFFE8EBF5))),
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Categoría de votación',
                style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF6B7280)),
              ),
              const SizedBox(height: 10),
              if (_votaciones.isEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Text(
                    'No hay categorías configuradas.',
                    style: GoogleFonts.inter(
                        fontSize: 13, color: const Color(0xFFDC2626)),
                  ),
                )
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _votaciones.map((v) {
                      final isSelected = v == _votacionSeleccionada;
                      return GestureDetector(
                        onTap: () {
                          setState(() => _votacionSeleccionada = v);
                          _cargarProgreso(v);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 9),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF6366F1)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF6366F1)
                                  : const Color(0xFFE5E7EB),
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: const Color(0xFF6366F1)
                                          .withOpacity(0.25),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : [],
                          ),
                          child: Text(
                            v.nombre,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? Colors.white
                                  : const Color(0xFF6B7280),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGlobalIndicators() {
    final estado = _progresoActual!.estado;
    final fechaCierre = _progresoActual!.fechaCierre;
    final total = _progresoActual!.participacionTotal;
    final esPop = _progresoActual!.esPopular;
    final esExp = _progresoActual!.esExperta;

    String tipoVotacion = 'Desconocido';
    if (esPop && esExp) {
      tipoVotacion = 'Mixta';
    } else if (esPop) {
      tipoVotacion = 'Solo Público';
    } else if (esExp) {
      tipoVotacion = 'Solo Jurado';
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _GlassIndicatorCard(
                icon: Icons.radio_button_checked_rounded,
                label: 'Estado',
                value: estado,
                valueColor: _getColorEstado(estado),
                bgColor: _getBgEstado(estado),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _GlassIndicatorCard(
                icon: Icons.schedule_rounded,
                label: 'Cierre',
                value: fechaCierre != null
                    ? DateFormat('dd/MM HH:mm').format(fechaCierre)
                    : 'Sin cierre',
                valueColor: const Color(0xFF6366F1),
                bgColor: const Color(0xFFEEF2FF),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _GlassIndicatorCard(
                icon: Icons.how_to_vote_rounded,
                label: 'Participación',
                value: '$total votos',
                valueColor: const Color(0xFF8B5CF6),
                bgColor: const Color(0xFFF5F3FF),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _GlassIndicatorCard(
                icon: Icons.groups_rounded,
                label: 'Tipo',
                value: tipoVotacion,
                valueColor: const Color(0xFF0EA5E9),
                bgColor: const Color(0xFFEFF6FF),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRankingSection() {
    final mixta = _progresoActual!.esPopular && _progresoActual!.esExperta;
    final currentList = _verRankingExperto
        ? _progresoActual!.rankingExperto
        : _progresoActual!.rankingPopular;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD97706).withOpacity(0.10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.emoji_events_rounded,
                      size: 16, color: Color(0xFFD97706)),
                ),
                const SizedBox(width: 10),
                Text('Ranking Provisional',
                    style: GoogleFonts.inter(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF111827))),
              ],
            ),
            if (mixta)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(100),
                ),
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
        const SizedBox(height: 16),
        _buildRankingList(currentList),
      ],
    );
  }

  Widget _tabButton(String title, bool isSelected) {
    return GestureDetector(
      onTap: () => setState(() => _verRankingExperto = title == 'Experto'),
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
                    color: const Color(0xFF6366F1).withOpacity(0.10),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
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

  Widget _buildRankingList(List<ItemProgresoDTO> ranking) {
    if (ranking.isEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.80),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE8EBF5)),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.hourglass_empty_rounded,
                      size: 32, color: Color(0xFFD1D5DB)),
                  const SizedBox(height: 12),
                  Text('Aún no hay votos para mostrar',
                      style: GoogleFonts.inter(
                          fontSize: 14, color: const Color(0xFF9CA3AF))),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final maxValor = _obtenerMaximoRanking(ranking);

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.88),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8EBF5)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF6366F1).withOpacity(0.05),
                blurRadius: 24,
                offset: const Offset(0, 6),
              ),
            ],
          ),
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

              Widget rowContent = Container(
                color: isFirst
                    ? const Color(0xFFFFFBEB).withOpacity(0.40)
                    : Colors.transparent,
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 14),
                child: Row(
                  children: [
                    // Position badge
                    Container(
                      width: isTop3 ? 36 : 32,
                      height: isTop3 ? 36 : 32,
                      decoration: BoxDecoration(
                        color: isTop3
                            ? medalBgs[index]
                            : const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(10),
                        border: isFirst
                            ? Border.all(
                                color: const Color(0xFFD97706)
                                    .withOpacity(0.40), width: 1.5)
                            : null,
                        boxShadow: isFirst ? [
                          BoxShadow(color: const Color(0xFFD97706).withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 2)),
                        ] : null,
                      ),
                      alignment: Alignment.center,
                      child: isTop3
                          ? Text(medals[index],
                              style: TextStyle(fontSize: isFirst ? 18 : 15))
                          : Text(
                              '${index + 1}',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF9CA3AF),
                              ),
                            ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 2,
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
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          Container(
                            height: 6,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(100),
                            ),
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
                                borderRadius: BorderRadius.circular(100),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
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

              // Animación épica staggered para top 3
              if (isTop3) {
                final delay = Duration(milliseconds: index * 130);
                return TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: Duration(milliseconds: 550 + index * 80),
                  curve: Curves.easeOutBack,
                  builder: (context, value, child) => Transform.translate(
                    offset: Offset(0, 18 * (1 - value)),
                    child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
                  ),
                  child: FutureBuilder(
                    future: Future.delayed(delay),
                    builder: (_, snap) => snap.connectionState == ConnectionState.done
                        ? rowContent
                        : const SizedBox(height: 64),
                  ),
                );
              }
              return rowContent;
            },
          ),
        ),
      ),
    );
  }
}

class _GlassIndicatorCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color valueColor;
  final Color bgColor;

  const _GlassIndicatorCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.valueColor,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.85),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE8EBF5)),
            boxShadow: [
              BoxShadow(
                color: valueColor.withOpacity(0.07),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: bgColor, borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: valueColor, size: 18),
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
                    const SizedBox(height: 3),
                    Text(
                      value,
                      style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: valueColor),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
