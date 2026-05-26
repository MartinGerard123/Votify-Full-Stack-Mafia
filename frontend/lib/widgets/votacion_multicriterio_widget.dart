import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/votacion_criterio_dto.dart';

class VotacionMulticriterioWidget extends StatefulWidget {
  final List<VotacionCriterioDTO> criterios;
  final void Function(Map<int, double> notas) onNotasChanged;

  const VotacionMulticriterioWidget({
    super.key,
    required this.criterios,
    required this.onNotasChanged,
  });

  @override
  State<VotacionMulticriterioWidget> createState() => _VotacionMulticriterioWidgetState();
}

class _VotacionMulticriterioWidgetState extends State<VotacionMulticriterioWidget> {
  final Map<int, TextEditingController> _controllers = {};

  @override
  void initState() {
    super.initState();
    for (final c in widget.criterios) {
      _controllers[c.idCriterio] = TextEditingController();
    }
  }

  @override
  void dispose() {
    for (final ctrl in _controllers.values) ctrl.dispose();
    super.dispose();
  }

  void _notificarCambio() {
    final Map<int, double> notas = {};
    for (final c in widget.criterios) {
      final val = double.tryParse(_controllers[c.idCriterio]?.text ?? '');
      if (val != null) notas[c.idCriterio] = val;
    }
    widget.onNotasChanged(notas);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.criterios.isEmpty) {
      return Center(
        child: CircularProgressIndicator(
          valueColor: const AlwaysStoppedAnimation(Color(0xFF6366F1)),
          strokeWidth: 2,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFEEF2FF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.2)),
          ),
          child: Row(
            children: [
              const Icon(Icons.tune_rounded, color: Color(0xFF6366F1), size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Evalúa cada criterio. El sistema calculará el promedio ponderado automáticamente.',
                  style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF4F46E5)),
                ),
              ),
            ],
          ),
        ),
        ...widget.criterios.map((c) {
          final ctrl = _controllers[c.idCriterio]!;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE8EBF5), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6366F1).withOpacity(0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        c.nombre,
                        style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF111827)),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Peso: ${(c.peso * 100).toStringAsFixed(0)}%',
                        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF6366F1)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: ctrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: GoogleFonts.inter(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Nota entre ${c.valorMin.toStringAsFixed(0)} y ${c.valorMax.toStringAsFixed(0)}',
                    hintStyle: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF9CA3AF)),
                    suffixText: '/ ${c.valorMax.toStringAsFixed(0)}',
                    suffixStyle: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF9CA3AF)),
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
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  ),
                  onChanged: (_) => _notificarCambio(),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
