import 'package:flutter/material.dart';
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
        
        // Determina el puntaje según la posición seleccionada.
        double puntos = 0;
        if (rank == 1) puntos = 10.0;
        if (rank == 2) puntos = 5.0;
        if (rank == 3) puntos = 3.0;
        
        votos.add(VotoSimple(idProyecto: id, puntuacion: puntos));
      }
    });

    // Verifica que no haya elementos duplicados antes de confirmar las opciones.
    bool isValid = !hasDuplicates && usedRanks.isNotEmpty;
    widget.onVotosChanged(votos, isValid);
  }

  @override
  Widget build(BuildContext context) {
    List<int> rangosAsignados = _rankings.values.where((v) => v != null).cast<int>().toList();
    bool hayDuplicados = rangosAsignados.length != rangosAsignados.toSet().length;

    return Column(
      children: [
        if (hayDuplicados)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: const Row(
              children: [
                Icon(Icons.error_outline, color: Colors.red),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'No puedes asignar el mismo puesto a dos proyectos distintos.',
                    style: TextStyle(color: Colors.red),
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
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                title: Text(p['nombre'] ?? ''),
                trailing: DropdownButton<int>(
                  value: _rankings[p['id']],
                  hint: const Text('Puesto'),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('1er Puesto 🥇')),
                    DropdownMenuItem(value: 2, child: Text('2do Puesto 🥈')),
                    DropdownMenuItem(value: 3, child: Text('3er Puesto 🥉')),
                  ],
                  onChanged: (val) {
                    setState(() => _rankings[p['id']] = val);
                    _notificarCambios();
                  },
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}