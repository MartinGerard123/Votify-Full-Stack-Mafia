import 'package:flutter/material.dart';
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
      _puntuaciones[p['id']] = 5.0; // Valor inicial estándar
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _notificarCambios());
  }

  void _notificarCambios() {
    List<VotoSimple> votos = _puntuaciones.entries.map((e) {
      return VotoSimple(
        idProyecto: e.key,
        puntuacion: e.value,
        comentario: _comentarios[e.key],
      );
    }).toList();
    
    widget.onVotosChanged(votos, true); // En el modo estándar siempre es válido
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: widget.proyectos.length,
      itemBuilder: (context, index) {
        final p = widget.proyectos[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p['nombre'] ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Text('1'),
                    Expanded(
                      child: Slider(
                        value: _puntuaciones[p['id']] ?? 5.0,
                        min: 1, max: 10, divisions: 9,
                        label: _puntuaciones[p['id']]?.toStringAsFixed(0),
                        activeColor: Colors.blueAccent,
                        onChanged: (val) {
                          setState(() => _puntuaciones[p['id']] = val);
                          _notificarCambios();
                        },
                      ),
                    ),
                    const Text('10'),
                  ],
                ),
                TextField(
                  decoration: InputDecoration(labelText: 'Dejar un comentario', border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
                  maxLines: 2,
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