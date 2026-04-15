import 'package:flutter/material.dart';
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

  double get _puntosAsignadosTotales {
    return _puntos.values.fold(0.0, (sum, val) => sum + val);
  }
  
  @override
  void dispose() {
    for (var c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _notificarCambios() {
    List<VotoSimple> votos = [];

    _puntos.forEach((id, pts) {
      if (pts > 0) {
        votos.add(VotoSimple(idProyecto: id, puntuacion: pts));
      }
    });

    bool isValid = (_puntosAsignadosTotales + widget.puntosYaGastados) <= widget.puntosMaximos && _puntosAsignadosTotales > 0;
    widget.onVotosChanged(votos, isValid);
  }

  @override
  Widget build(BuildContext context) {
    double restantes = widget.puntosMaximos - widget.puntosYaGastados - _puntosAsignadosTotales;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: restantes >= 0 ? Colors.blue.shade50 : Colors.red.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: restantes >= 0 ? Colors.blue.shade200 : Colors.red.shade200),
          ),
          child: Row(
            children: [
              Icon(restantes >= 0 ? Icons.info_outline : Icons.error_outline, 
                   color: restantes >= 0 ? Colors.blue : Colors.red),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Puntos restantes: ${restantes.toInt()} / ${widget.puntosMaximos.toInt()}',
                  style: TextStyle(
                    fontSize: 16, 
                    fontWeight: FontWeight.bold,
                    color: restantes >= 0 ? Colors.blue.shade700 : Colors.red,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (widget.puntosYaGastados > 0)
          Padding(
            padding: const EdgeInsets.only(top: 8.0, left: 4),
            child: Text('Ya has gastado ${widget.puntosYaGastados.toInt()} pts en otros proyectos.', style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ),
        const SizedBox(height: 16),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: widget.proyectos.length,
          itemBuilder: (context, index) {
            final p = widget.proyectos[index];
            final puntosActuales = _puntos[p['id']]!;
            
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p['nombre'] ?? 'Proyecto', style: const TextStyle(fontWeight: FontWeight.bold)),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _controllers[p['id']],
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              hintText: 'Ej. 50',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              isDense: true,
                            ),
                            onChanged: (val) {
                              setState(() => _puntos[p['id']] = double.tryParse(val) ?? 0.0);
                              _notificarCambios();
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}