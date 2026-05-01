import 'package:flutter/material.dart';
import '../models/VotacionDTO.dart';
import '../services/session_manager.dart';
import '../services/RankingService.dart'; 
import 'panel_evaluacion_screen.dart';
import '../services/proyecto_service.dart';
import '../services/votacion_service.dart';
import 'VerComentariosScreen.dart';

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
  final VotacionService _votacionService = VotacionService();

  late Future<List<dynamic>> _proyectosFuture;
  
  List<VotacionDTO> _votaciones = [];
  VotacionDTO? _votacionSeleccionada;
  bool _isLoadingVotaciones = true;
  // UT-2: indica si la votación seleccionada permite autovoto
  bool _permiteAutovoto = true;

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

      // cargar permiteAutovoto de la votación inicial
      if (_votaciones.isNotEmpty) {
        try {
          final datos = await _votacionService.obtenerPorId(_votaciones.first.id);
          if (mounted) {
            setState(() {
              _permiteAutovoto = datos?['permiteAutovoto'] == true;
            });
          }
        } catch (_) {}
      }
    } catch (e) {
      setState(() {
        _isLoadingVotaciones = false;
      });
      debugPrint("Error al cargar votaciones: $e");
    }
  }

  bool _puedeVerInterfazVotacion() {
    // Comprueba si el usuario tiene algún tipo de permiso para ver el panel de votación
    if (widget.rolUsuario == 'ORGANIZADOR') return false;
    if (widget.rolUsuario == 'PUBLICO' && widget.estadoEvento != 'ACTIVO') return false;
    return true;
  }

  bool _puedeVotarEnCategoriaActual() {
    if (!_puedeVerInterfazVotacion() || _votacionSeleccionada == null) return false;

    // El Jurado solo puede votar en categorías de Votación Experta
    if (widget.rolUsuario == 'JURADO') {
      return _votacionSeleccionada!.votacionExperta;
    } 
    // Participantes y Público solo pueden votar en Votación Popular
    else if (widget.rolUsuario == 'PARTICIPANTE' || widget.rolUsuario == 'PUBLICO') {
      return _votacionSeleccionada!.votacionPopular;
    }
    
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final mostrarInterfaz = _puedeVerInterfazVotacion();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        title: Text(mostrarInterfaz ? 'Votar: ${widget.nombreEvento}' : 'Proyectos: ${widget.nombreEvento}'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body: Column(
        children: [
          // Si no puede votar, ocultamos el contenedor de selección de categoría entero
          if (mostrarInterfaz)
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
                      onChanged: (val) async {
                        setState(() {
                          _votacionSeleccionada = val;
                        });
                        // UT-2: cargar permiteAutovoto de la votación seleccionada
                        if (val != null) {
                          try {
                            final datos = await _votacionService.obtenerPorId(val.id);
                            if (mounted) {
                              setState(() {
                                _permiteAutovoto = datos?['permiteAutovoto'] == true;
                              });
                            }
                          } catch (_) {}
                        }
                      },
                    ),
                ],
              ),
            ),
            
          if (mostrarInterfaz)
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

                            // Botón de comentarios visible para todos los roles
                            // Solo si el evento está ACTIVO o FINALIZADO/TERMINADO
                            if (widget.estadoEvento == 'ACTIVO' || widget.estadoEvento == 'FINALIZADO' || widget.estadoEvento == 'TERMINADO') ...[
                              const SizedBox(width: 10),
                              IconButton(
                                icon: const Icon(Icons.comment, color: Colors.purple),
                                tooltip: 'Ver Comentarios',
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => VerComentariosScreen(
                                        idProyecto: p['id'] as int,
                                        tituloProyecto: p['titulo'] ?? 'Sin título',
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                            
                            // Mostramos el botón de votar solo si tiene permiso en ESTA categoría
                            if (_puedeVotarEnCategoriaActual()) ...[
                              const SizedBox(width: 15),
                              Builder(builder: (context) {
                                // comprobar si este proyecto es del usuario actual
                                final int idUsuario = SessionManager.idUsuario ?? -1;
                                // El proyecto tiene una lista de participantes, verificamos si el usuario actual está en ella
                                final List<dynamic> participantes = (p['participantes'] as List<dynamic>?) ?? [];
                                final bool esSuPropio = participantes.any((part) => 
                                  part['idUsuario']?.toString() == idUsuario.toString() ||
                                  part['id']?.toString() == idUsuario.toString()
);
                                final bool bloqueado = esSuPropio && !_permiteAutovoto;

                                return Tooltip(
                                  message: bloqueado ? 'No puedes votar tu propio proyecto' : '',
                                  child: ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: bloqueado ? Colors.grey : Colors.blue,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                                    ),
                                    // onPressed = null deshabilita el botón
                                    onPressed: bloqueado ? null : () {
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
                                    icon: Icon(bloqueado ? Icons.lock : Icons.how_to_vote, size: 18),
                                    label: Text(bloqueado ? 'Bloqueado' : 'Votar'),
                                  ),
                                );
                              }),
                          ] else if (mostrarInterfaz && _votacionSeleccionada != null) ...[
                            // Si tiene la interfaz abierta pero no puede votar en esta categoría concreta
                            const SizedBox(width: 15),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(8)
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.lock, color: Colors.grey, size: 16),
                                  SizedBox(width: 5),
                                  Text('No autorizado', style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold))
                                ],
                              ),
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