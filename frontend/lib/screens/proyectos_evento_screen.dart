import 'package:flutter/material.dart';
import 'panel_evaluacion_screen.dart';
import '../services/proyecto_service.dart';

class ProyectosEventoScreen extends StatefulWidget {
  final int idEvento;
  final String nombreEvento;
  final String estadoEvento;

  const ProyectosEventoScreen({
    super.key, 
    required this.idEvento, 
    required this.nombreEvento,
    required this.estadoEvento,
  });

  @override
  State<ProyectosEventoScreen> createState() => _ProyectosEventoScreenState();
}

class _ProyectosEventoScreenState extends State<ProyectosEventoScreen> {
  final ProyectoService _proyectoService = ProyectoService();
  late Future<List<dynamic>> _proyectosFuture;

  @override
  void initState() {
    super.initState();
    _proyectosFuture = _proyectoService.obtenerProyectosPorEvento(widget.idEvento);
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Proyectos de ${widget.nombreEvento}')),
      body: FutureBuilder<List<dynamic>>(
        future: _proyectosFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No hay proyectos para este evento.'));
          }

          final proyectos = snapshot.data!;

          return ListView.builder(
            itemCount: proyectos.length,
            itemBuilder: (context, index) {
              final p = proyectos[index];
              return ListTile(
                title: Text(p['titulo'] ?? 'Sin título'),
                subtitle: Text(p['descripcion'] ?? 'Sin descripción'),
                trailing: ElevatedButton(
                  // Si el evento no está ACTIVO, el botón se deshabilita poniéndolo a null
                  onPressed: widget.estadoEvento == 'ACTIVO'
                      ? () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => PanelEvaluacionScreen(
                                idProyecto: p['id'] as int,
                                idEvento: widget.idEvento,
                                tituloProyecto: p['titulo'] ?? 'Sin título',
                                descripcionProyecto: p['descripcion'] ?? 'Sin descripción',
                              ),
                            ),
                          );
                        }
                      : null,
                  child: const Text('Evaluar'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}