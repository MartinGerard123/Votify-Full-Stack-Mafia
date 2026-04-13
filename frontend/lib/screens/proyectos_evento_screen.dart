import 'package:flutter/material.dart';
import 'panel_evaluacion_screen.dart';

class ProyectosEventoScreen extends StatelessWidget {
  final int idEvento;
  final String nombreEvento;

  const ProyectosEventoScreen({super.key, required this.idEvento, required this.nombreEvento});

  @override
  Widget build(BuildContext context) {
    // Proyectos simulados (en el futuro vendrán del backend)
    final proyectosSimulados = [
      {'id': 1, 'titulo': 'EcoUrban Hub', 'desc': 'Agricultura urbana y energía renovable.'},
      {'id': 2, 'titulo': 'SmartWater', 'desc': 'Gestión eficiente del agua en hogares.'},
    ];

    return Scaffold(
      appBar: AppBar(title: Text('Proyectos de $nombreEvento')),
      body: ListView.builder(
        itemCount: proyectosSimulados.length,
        itemBuilder: (context, index) {
          final p = proyectosSimulados[index];
          return ListTile(
            title: Text(p['titulo'] as String),
            subtitle: Text(p['desc'] as String),
            trailing: ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PanelEvaluacionScreen(
                      idProyecto: p['id'] as int,
                      idEvento: idEvento, // 🔥 ESTA ES LA LÍNEA QUE FALTA
                      tituloProyecto: p['titulo'] as String,
                      descripcionProyecto: p['desc'] as String,
                    ),
                  ),
                );
              },
              child: const Text('Evaluar'),
            ),
          );
        },
      ),
    );
  }
}