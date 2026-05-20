import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/voto_bulk_dto.dart';

class VotacionRankingWidget extends StatefulWidget {
  final List<Map<String, dynamic>> proyectos;
  final Function(List<VotoSimple>, bool) onVotosChanged;

  const VotacionRankingWidget({
    super.key,
    required this.proyectos,
    required this.onVotosChanged,
  });

  @override
  State<VotacionRankingWidget> createState() => _VotacionRankingWidgetState();
}

class _VotacionRankingWidgetState extends State<VotacionRankingWidget> {
  final Map<int, int?> _rankings = {};

  @override
  void initState() {
    super.initState();
    for (var p in widget.proyectos) {
      _rankings[p['id']] = null;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _notificarCambios());
  }

  void _notificarCambios() {
    List<VotoSimple> votos = [];
    List<int> usedRanks = [];
    bool hasDuplicates = false;

    _rankings.forEach((id, rank) {
      if (rank != null) {
        if (usedRanks.contains(rank)) hasDuplicates = true;
        usedRanks.add(rank);
        double puntos = rank == 1 ? 10.0 : rank == 2 ? 5.0 : 3.0;
        votos.add(VotoSimple(idProyecto: id, puntuacion: puntos));
      }
    });

    widget.onVotosChanged(votos, !hasDuplicates && usedRanks.isNotEmpty);
  }

  Color _rankColor(int rank) {
    if (rank == 1) return const Color(0xFFF59E0B);
    if (rank == 2) return const Color(0xFF94A3B8);
    return const Color(0xFFB45309);
  }

  String _rankLabel(int rank) {
    if (rank == 1) return '1er Puesto';
    if (rank == 2) return '2do Puesto';
    return '3er Puesto';
  }

  @override
  Widget build(BuildContext context) {
    final rangosAsignados = _rankings.values.where((v) => v != null).cast<int>().toList();
    final hayDuplicados = rangosAsignados.length != rangosAsignados.toSet().length;

    return Column(
      children: [
        if (hayDuplicados)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline_rounded, color: Color(0xFFEF4444), size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'No puedes asignar el mismo puesto a dos proyectos distintos.',
                    style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFFEF4444)),
                  ),
                ),
              ],
            ),
          ),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: widget.proyectos.length,
          itemBuilder: (context, index) {
            final p = widget.proyectos[index];
            final selectedRank = _rankings[p['id']];
            final rankColor = selectedRank != null ? _rankColor(selectedRank) : const Color(0xFF9CA3AF);

            return AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: selectedRank != null ? rankColor.withOpacity(0.05) : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selectedRank != null ? rankColor.withOpacity(0.35) : const Color(0xFFE8EBF5),
                  width: selectedRank != null ? 1.5 : 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: rankColor.withOpacity(selectedRank != null ? 0.08 : 0.03),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 34, height: 34,
                    margin: const EdgeInsets.only(right: 12),
                    decoration: BoxDecoration(
                      color: selectedRank != null ? rankColor.withOpacity(0.15) : const Color(0xFFF3F4F6),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        selectedRank != null ? '$selectedRank' : '—',
                        style: GoogleFonts.inter(
                          fontSize: 13, fontWeight: FontWeight.w700,
                          color: selectedRank != null ? rankColor : const Color(0xFF9CA3AF),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      p['nombre'] ?? '',
                      style: GoogleFonts.inter(
                        fontSize: 14, fontWeight: FontWeight.w600,
                        color: const Color(0xFF111827),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    decoration: BoxDecoration(
                      color: selectedRank != null ? rankColor.withOpacity(0.07) : const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selectedRank != null ? rankColor.withOpacity(0.25) : const Color(0xFFE5E7EB),
                      ),
                    ),
                    child: DropdownButton<int>(
                      value: selectedRank,
                      hint: Text('Asignar', style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF9CA3AF))),
                      underline: const SizedBox(),
                      icon: Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: selectedRank != null ? rankColor : const Color(0xFF9CA3AF)),
                      style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF111827)),
                      items: [1, 2, 3].map((rank) {
                        final c = _rankColor(rank);
                        return DropdownMenuItem(
                          value: rank,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 20, height: 20,
                                decoration: BoxDecoration(color: c.withOpacity(0.15), shape: BoxShape.circle),
                                child: Center(
                                  child: Text('$rank', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: c)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(_rankLabel(rank), style: GoogleFonts.inter(fontSize: 13)),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setState(() => _rankings[p['id']] = val);
                        _notificarCambios();
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
