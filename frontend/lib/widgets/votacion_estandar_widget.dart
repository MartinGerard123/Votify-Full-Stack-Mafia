import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/voto_bulk_dto.dart';

class VotacionEstandarWidget extends StatefulWidget {
  final List<Map<String, dynamic>> proyectos;
  final Function(List<VotoSimple>, bool) onVotosChanged;

  const VotacionEstandarWidget({
    super.key,
    required this.proyectos,
    required this.onVotosChanged,
  });

  @override
  State<VotacionEstandarWidget> createState() => _VotacionEstandarWidgetState();
}

class _VotacionEstandarWidgetState extends State<VotacionEstandarWidget> {
  final Map<int, double> _puntuaciones = {};
  final Map<int, String> _comentarios = {};

  @override
  void initState() {
    super.initState();
    for (var p in widget.proyectos) {
      _puntuaciones[p['id']] = 5.0;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _notificarCambios());
  }

  void _notificarCambios() {
    final votos = _puntuaciones.entries.map((e) => VotoSimple(
      idProyecto: e.key,
      puntuacion: e.value,
      comentario: _comentarios[e.key],
    )).toList();
    widget.onVotosChanged(votos, true);
  }

  Color _scoreColor(double score) {
    if (score <= 3) return const Color(0xFFEF4444);
    if (score <= 5) return const Color(0xFFF97316);
    if (score <= 7) return const Color(0xFF6366F1);
    return const Color(0xFF059669);
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: widget.proyectos.length,
      itemBuilder: (context, index) {
        final p = widget.proyectos[index];
        final score = _puntuaciones[p['id']] ?? 5.0;
        final color = _scoreColor(score);

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8EBF5), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.07),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: const Color(0xFF6366F1).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Text(
                          '${index + 1}',
                          style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: const Color(0xFF6366F1)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        p['nombre'] ?? '',
                        style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600, color: const Color(0xFF111827)),
                      ),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: color.withOpacity(0.3)),
                      ),
                      child: Text(
                        score.toStringAsFixed(0),
                        style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700, color: color),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text('1', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500, color: const Color(0xFF9CA3AF))),
                    Expanded(
                      child: SliderTheme(
                        data: SliderThemeData(
                          activeTrackColor: color,
                          inactiveTrackColor: color.withOpacity(0.15),
                          thumbColor: color,
                          overlayColor: color.withOpacity(0.1),
                          trackHeight: 4,
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                        ),
                        child: Slider(
                          value: score,
                          min: 1, max: 10, divisions: 9,
                          onChanged: (val) {
                            setState(() => _puntuaciones[p['id']] = val);
                            _notificarCambios();
                          },
                        ),
                      ),
                    ),
                    Text('10', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500, color: const Color(0xFF9CA3AF))),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  style: GoogleFonts.inter(fontSize: 13),
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: 'Comentario opcional...',
                    hintStyle: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF9CA3AF)),
                    filled: true,
                    fillColor: const Color(0xFFF9FAFB),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: color, width: 1.5),
                    ),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  onChanged: (val) {
                    _comentarios[p['id']] = val;
                    _notificarCambios();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
