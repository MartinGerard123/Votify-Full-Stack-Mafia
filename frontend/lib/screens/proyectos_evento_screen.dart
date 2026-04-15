import 'package:flutter/material.dart';
import 'package:frontend/models/VotacionDTO.dart';
import 'package:frontend/services/session_manager.dart';
import 'package:frontend/services/RankingService.dart'; 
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
        _votaciones = votaciones;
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

  // Lógica de Permisos
  bool _usuarioPuedeVotar() {
    if (_votacionSeleccionada == null) return false;

    String miRol = SessionManager.rol ?? '';

    if (miRol == 'Participante' && _votacionSeleccionada!.votacionPopular) {
      return true;
    } else if (miRol == 'Jurado' && _votacionSeleccionada!.votacionExperta) {
      return true;
    }
    
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        title: Text('Votar: ${widget.nombreEvento}'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body: Column(
        children: [
          // SELECTOR DE CATEGORÍA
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
          
          const SizedBox(height: 10),

          // LISTA DE PROYECTOS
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
                final puedeVotar = _usuarioPuedeVotar();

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
                            
                            const SizedBox(width: 15),
                            
                            if (puedeVotar)
                              if (widget.estadoEvento == 'ACTIVO')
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
                              else
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade200,
                                    borderRadius: BorderRadius.circular(8)
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.lock, color: Colors.grey, size: 16),
                                      const SizedBox(width: 5),
                                      Text(
                                        widget.estadoEvento == 'CREADO' ? 'No ha empezado' : 'Finalizado',
                                        style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold),
                                      )
                                    ],
                                  ),
                                )
                            else
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(8)
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.lock, color: Colors.grey, size: 16),
                                    const SizedBox(width: 5),
                                    Text(
                                      SessionManager.rol == 'Jurado' ? 'Solo Público' : 'Solo Jurado',
                                      style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold),
                                    )
                                  ],
                                ),
                              )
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