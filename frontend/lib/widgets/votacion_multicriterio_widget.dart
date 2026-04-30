import 'package:flutter/material.dart';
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
    for (final ctrl in _controllers.values) {
      ctrl.dispose();
    }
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
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.purple.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.purple.shade200),
          ),
          child: Row(
            children: [
              Icon(Icons.tune, color: Colors.purple.shade700, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Evalúa cada criterio con la nota correspondiente. '
                  'El sistema calculará el promedio ponderado automáticamente.',
                  style: TextStyle(fontSize: 12, color: Colors.purple.shade700),
                ),
              ),
            ],
          ),
        ),
        ...widget.criterios.map((c) {
          final ctrl = _controllers[c.idCriterio]!;
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        c.nombre,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Peso: ${c.peso.toStringAsFixed(0)}%',
                        style: const TextStyle(fontSize: 11, color: Colors.blue),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: ctrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    hintText:
                        'Nota entre ${c.valorMin.toStringAsFixed(0)} y ${c.valorMax.toStringAsFixed(0)}',
                    border: const OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                    suffixText: '/ ${c.valorMax.toStringAsFixed(0)}',
                    isDense: true,
                  ),
                  onChanged: (_) => _notificarCambio(),
                ),
                const SizedBox(height: 2),
                Text(
                  'Rango válido: ${c.valorMin.toStringAsFixed(0)} – ${c.valorMax.toStringAsFixed(0)}',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
