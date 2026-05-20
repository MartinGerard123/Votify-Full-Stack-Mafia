import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/voto_bulk_dto.dart';

class VotacionRepartoWidget extends StatefulWidget {
  final List<Map<String, dynamic>> proyectos;
  final double puntosMaximos;
  final double puntosYaGastados;
  final Function(List<VotoSimple>, bool) onVotosChanged;

  const VotacionRepartoWidget({
    super.key,
    required this.proyectos,
    required this.puntosMaximos,
    this.puntosYaGastados = 0.0,
    required this.onVotosChanged,
  });

  @override
  State<VotacionRepartoWidget> createState() => _VotacionRepartoWidgetState();
}

class _VotacionRepartoWidgetState extends State<VotacionRepartoWidget> {
  final Map<int, double> _puntos = {};
  final Map<int, TextEditingController> _controllers = {};

  @override
  void initState() {
    super.initState();
    for (var p in widget.proyectos) {
      _puntos[p['id']] = 0.0;
      _controllers[p['id']] = TextEditingController();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _notificarCambios());
  }

  @override
  void dispose() {
    for (var c in _controllers.values) c.dispose();
    super.dispose();
  }

  double get _puntosAsignadosTotales =>
      _puntos.values.fold(0.0, (sum, val) => sum + val);

  void _notificarCambios() {
    List<VotoSimple> votos = [];
    _puntos.forEach((id, pts) {
      if (pts > 0) votos.add(VotoSimple(idProyecto: id, puntuacion: pts));
    });
    final isValid = (_puntosAsignadosTotales + widget.puntosYaGastados) <= widget.puntosMaximos &&
        _puntosAsignadosTotales > 0;
    widget.onVotosChanged(votos, isValid);
  }

  @override
  Widget build(BuildContext context) {
    final restantes = widget.puntosMaximos - widget.puntosYaGastados - _puntosAsignadosTotales;
    final isOver = restantes < 0;
    final progress = ((_puntosAsignadosTotales + widget.puntosYaGastados).clamp(0, widget.puntosMaximos)) /
        widget.puntosMaximos;
    final activeColor = isOver ? const Color(0xFFEF4444) : const Color(0xFF6366F1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isOver ? const Color(0xFFFEF2F2) : const Color(0xFFEEF2FF),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: activeColor.withOpacity(0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isOver ? Icons.error_outline_rounded : Icons.account_balance_wallet_rounded,
                    color: activeColor, size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isOver
                          ? 'Has superado el límite de puntos'
                          : 'Puntos disponibles: ${restantes.toInt()} / ${widget.puntosMaximos.toInt()}',
                      style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: activeColor),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress.toDouble(),
                  minHeight: 6,
                  backgroundColor: activeColor.withOpacity(0.12),
                  valueColor: AlwaysStoppedAnimation(activeColor),
                ),
              ),
              if (widget.puntosYaGastados > 0) ...[
                const SizedBox(height: 6),
                Text(
                  'Gastados en otros proyectos: ${widget.puntosYaGastados.toInt()} pts',
                  style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF6B7280)),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: widget.proyectos.length,
          itemBuilder: (context, index) {
            final p = widget.proyectos[index];
            final pts = _puntos[p['id']]!;
            final hasPoints = pts > 0;

            return AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: hasPoints ? const Color(0xFFEEF2FF) : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: hasPoints ? const Color(0xFF6366F1).withOpacity(0.3) : const Color(0xFFE8EBF5),
                  width: hasPoints ? 1.5 : 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6366F1).withOpacity(hasPoints ? 0.07 : 0.03),
                    blurRadius: 10, offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: hasPoints
                          ? const Color(0xFF6366F1).withOpacity(0.15)
                          : const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        '${index + 1}',
                        style: GoogleFonts.inter(
                          fontSize: 14, fontWeight: FontWeight.w700,
                          color: hasPoints ? const Color(0xFF6366F1) : const Color(0xFF9CA3AF),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      p['nombre'] ?? 'Proyecto',
                      style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF111827)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 95,
                    child: TextField(
                      controller: _controllers[p['id']],
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF111827)),
                      decoration: InputDecoration(
                        hintText: '0',
                        hintStyle: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF9CA3AF)),
                        suffixText: 'pts',
                        suffixStyle: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF9CA3AF)),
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
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      ),
                      onChanged: (val) {
                        setState(() => _puntos[p['id']] = double.tryParse(val) ?? 0.0);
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
