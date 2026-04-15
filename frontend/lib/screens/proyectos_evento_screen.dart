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
                                      idVotacion: p['idVotacion'] as int,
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
          ),
        ],
      ),
    );
  }
}