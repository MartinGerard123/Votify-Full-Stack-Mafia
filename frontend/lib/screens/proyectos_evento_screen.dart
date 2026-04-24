import 'package:flutter/material.dart';
import '../models/VotacionDTO.dart';
import '../services/session_manager.dart';
import '../services/RankingService.dart'; 
import 'panel_evaluacion_screen.dart';
import '../services/proyecto_service.dart';

class ProyectosEventoScreen extends StatefulWidget {
  final int idEvento;
  final String nombreEvento;
  final String estadoEvento;
  final String rolUsuario;

  const ProyectosEventoScreen({
    super.key, 
    required this.idEvento, 
    required this.nombreEvento, 
    required this.estadoEvento,
    required this.rolUsuario,
  });

  @override
  State<ProyectosEventoScreen> createState() => _ProyectosEventoScreenState();
}

class _ProyectosEventoScreenState extends State<ProyectosEventoScreen> {
  final ProyectoService _proyectoService = ProyectoService();
  final RankingService _rankingService = RankingService(); 

  late Future<List<dynamic>> _proyectosFuture;
  
  List<VotacionDTO> _votaciones = [];
  VotacionDTO? _votacionSeleccionada;
  bool _isLoadingVotaciones = true;

  @override
  void initState() {
    super.initState();
    _proyectosFuture = _proyectoService.obtenerProyectosPorEvento(widget.idEvento);
    _cargarVotaciones();
  }

  Future<void> _cargarVotaciones() async {
    try {
      final votaciones = await _rankingService.obtenerVotacionesPorEvento(widget.idEvento);
      setState(() {
        _votaciones = votaciones.cast<VotacionDTO>();
        _isLoadingVotaciones = false;
        if (_votaciones.isNotEmpty) {
          _votacionSeleccionada = _votaciones.first;
        }
      });
    } catch (e) {
      setState(() {
        _isLoadingVotaciones = false;
      });
      debugPrint("Error al cargar votaciones: $e");
    }
  }

  bool _usuarioPuedeVotar() {
    // El Organizador nunca vota. El Jurado y Participantes siempre pueden.
    if (widget.rolUsuario == 'ORGANIZADOR') return false;
    if (widget.rolUsuario != 'PUBLICO') return true;
    return widget.estadoEvento == 'ACTIVO'; // Público solo si está activo
  }

  @override
  Widget build(BuildContext context) {
    // Calculamos si puede votar desde el principio para adaptar toda la pantalla
    final puedeVotar = _usuarioPuedeVotar();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        title: Text(puedeVotar ? 'Votar: ${widget.nombreEvento}' : 'Proyectos: ${widget.nombreEvento}'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body: Column(
        children: [
          // Si no puede votar, ocultamos el contenedor de selección de categoría entero
          if (puedeVotar)
            Container(
              padding: const EdgeInsets.all(20),
              color: Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Selecciona la categoría a evaluar:', 
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 10),
                  
                  if (_isLoadingVotaciones)
                    const LinearProgressIndicator()
                  else if (_votaciones.isEmpty)
                    const Text('No hay categorías configuradas para este evento.', style: TextStyle(color: Colors.red))
                  else
                    DropdownButtonFormField<VotacionDTO>(
                      decoration: const InputDecoration(border: OutlineInputBorder()),
                      value: _votacionSeleccionada,
                      items: _votaciones.map((v) => DropdownMenuItem(
                        value: v, 
                        child: Text(v.nombre)
                      )).toList(),
                      onChanged: (val) {
                        setState(() {
                          _votacionSeleccionada = val;
                        });
                      },
                    ),
                ],
              ),
            ),
            
          if (puedeVotar)
            const SizedBox(height: 10),

          Expanded(
            child: FutureBuilder<List<dynamic>>(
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
                  padding: const EdgeInsets.all(10),
                  itemCount: proyectos.length,
                  itemBuilder: (context, index) {
                    final p = proyectos[index];
                    
                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p['titulo'] ?? 'Sin título', 
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  Text(p['descripcion'] ?? 'Sin descripción',
                                    maxLines: 2, overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: Colors.grey.shade600)),
                                ],
                              ),
                            ),
                            
                            // Si puede votar, le mostramos el botón Votar a la derecha. Si no, nada.
                            if (puedeVotar) ...[
                              const SizedBox(width: 15),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => PanelEvaluacionScreen(
                                        idProyecto: p['id'] as int,
                                        idEvento: widget.idEvento,
                                        idVotacion: _votacionSeleccionada!.id, 
                                        tituloProyecto: p['titulo'] ?? 'Sin título',
                                        descripcionProyecto: p['descripcion'] ?? 'Sin descripción',
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.how_to_vote, size: 18),
                                label: const Text('Votar'),
                              )
                            ]
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}