import 'package:flutter/material.dart';
import '../models/voto_bulk_dto.dart';

class VotacionRepartoWidget extends StatefulWidget {
  final List<Map<String, dynamic>> proyectos;
  final int puntosMaximos;
  final Function(List<VotoSimple>, bool) onVotosChanged;

  const VotacionRepartoWidget({
    super.key,
    required this.proyectos,
    required this.puntosMaximos,
    required this.onVotosChanged,
  });

  @override
  State<VotacionRepartoWidget> createState() => _VotacionRepartoWidgetState();
}

class _VotacionRepartoWidgetState extends State<VotacionRepartoWidget> {
  final Map<int, TextEditingController> _controladores = {};
  int _puntosUsados = 0;

  @override
  void initState() {
    super.initState();
    for (var p in widget.proyectos) {
      _controladores[p['id']] = TextEditingController()..addListener(_calcularPuntos);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _calcularPuntos());
  }

  @override
  void dispose() {
    for (var c in _controladores.values) { c.dispose(); }
    super.dispose();
  }

  void _calcularPuntos() {
    int suma = 0;
    List<VotoSimple> votos = [];

    _controladores.forEach((id, ctrl) {
      int val = int.tryParse(ctrl.text) ?? 0;
      suma += val;
      if (val > 0) {
        votos.add(VotoSimple(idProyecto: id, puntuacion: val.toDouble()));
      }
    });

    setState(() { _puntosUsados = suma; });
    bool isValid = suma <= widget.puntosMaximos;
    widget.onVotosChanged(votos, isValid); // Envía validez al padre
  }

  @override
  Widget build(BuildContext context) {
    int restantes = widget.puntosMaximos - _puntosUsados;
    bool excede = restantes < 0;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: excede ? Colors.red.shade50 : Colors.green.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: excede ? Colors.red.shade300 : Colors.green.shade300),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(excede ? Icons.warning_amber_rounded : Icons.check_circle_outline,
                  color: excede ? Colors.red : Colors.green),
              const SizedBox(width: 10),
              Text(
                'Puntos restantes: $restantes / ${widget.puntosMaximos}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: excede ? Colors.red.shade800 : Colors.green.shade800,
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
                trailing: SizedBox(
                  width: 80,
                  child: TextField(
                    controller: _controladores[p['id']],
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.zero),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}