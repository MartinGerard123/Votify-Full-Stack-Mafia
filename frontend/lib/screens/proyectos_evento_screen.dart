import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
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
  List<int> _proyectosVotadosIds = [];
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

  Future<void> _cargarProyectosVotados() async {
  if (_votacionSeleccionada == null) return;

  try {
    final int? idUsuario = await SessionManager.idUsuario;
    if (idUsuario == null) return;

    // Llamamos directamente al endpoint que filtra por Usuario y por Votación (Categoría) específica
    final url = Uri.parse('http://127.0.0.1:8080/api/votaciones/${_votacionSeleccionada!.id}/proyectos-votados/usuario/$idUsuario');
    final response = await http.get(url, headers: {
      'Content-Type': 'application/json; charset=UTF-8',
      'Authorization': 'Bearer ${SessionManager.token}',
    });

    if (response.statusCode == 200) {
      final List<dynamic> datos = json.decode(response.body);
      setState(() {
        _proyectosVotadosIds = datos.map((e) => (e as num).toInt()).toList();
      });
    }
  } catch (e) {
    debugPrint("Error al cargar proyectos votados: $e");
  }
}

  bool _puedeVotarEnCategoriaActual() {
    if (!_puedeVerInterfazVotacion() || _votacionSeleccionada == null) return false;

    if(_votacionSeleccionada!.estado != 'ACTIVA' && _votacionSeleccionada!.estado != 'PAUSADA') return false; 
    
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
      backgroundColor: const Color(0xFFF1F4F8), // Igualado al fondo de la HomePage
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
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
                ],
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Selecciona la categoría a evaluar:', 
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1F2937))),
                  const SizedBox(height: 12),
                  
                  if (_isLoadingVotaciones)
                    const LinearProgressIndicator()
                  else if (_votaciones.isEmpty)
                    const Text('No hay categorías configuradas para este evento.', style: TextStyle(color: Colors.red))
                  else
                    DropdownButtonFormField<VotacionDTO>(
                      decoration: InputDecoration(
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      value: _votacionSeleccionada,
                      items: _votaciones.map((v) => DropdownMenuItem(
                        value: v, 
                        child: Text(v.nombre)
                      )).toList(),
                      onChanged: (val) async {
                        setState(() {
                          _votacionSeleccionada = val;
                          _proyectosVotadosIds = [];
                        });
                        _cargarProyectosVotados();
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

                return GridView.builder(
                  padding: const EdgeInsets.all(24),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 450, // Cada item tendrá un ancho máximo de 450px
                    childAspectRatio: 3 / 2.8, // Ratio Ancho/Alto. Ajusta para que no sean muy altas
                    crossAxisSpacing: 20, // Espacio horizontal entre tarjetas
                    mainAxisSpacing: 20, // Espacio vertical entre tarjetas
                  ),
                  itemCount: proyectos.length,
                  itemBuilder: (context, index) {
                    final p = proyectos[index];
                    final bool yaVotado = _proyectosVotadosIds.contains(p['id']);

                    return Container(
                      // El GridView se encarga del espaciado, quitamos el margen
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
                        ],
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p['titulo'] ?? 'Sin título', 
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1F2937))),
                            const SizedBox(height: 8),
                            // Usamos Expanded para que la descripción ocupe el espacio sobrante
                            // y los botones queden siempre abajo, alineados en todas las tarjetas.
                            Expanded(
                              child: SingleChildScrollView( // Para descripciones muy largas
                                child: Text(p['descripcion'] ?? 'Sin descripción',
                                  style: TextStyle(color: Colors.grey.shade600, fontSize: 14, height: 1.5)),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Divider(color: Colors.grey.shade200, height: 1, thickness: 1),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                // Botón de comentarios visible para todos los roles
                                // Solo si el evento está ACTIVO o FINALIZADO/TERMINADO
                                if (widget.estadoEvento == 'ACTIVO' || widget.estadoEvento == 'FINALIZADO' || widget.estadoEvento == 'TERMINADO') ...[
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.purple.shade700,
                                      side: BorderSide(color: Colors.purple.shade200),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    ),
                                    icon: const Icon(Icons.chat_bubble_outline, size: 18),
                                    label: const Text('Comentarios'),
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) {
                                            int parsedId = 0;
                                            if (p['id'] is int) {
                                              parsedId = p['id'];
                                            } else if (p['id'] != null) {
                                              parsedId = int.tryParse(p['id'].toString()) ?? 0;
                                            }
                                            return VerComentariosScreen(
                                              idProyecto: parsedId,
                                              tituloProyecto: p['titulo'] ?? 'Sin título',
                                            );
                                          },
                                        ),
                                      );
                                    },
                                  ),
                                ],

                                // Mostramos el botón de votar solo si tiene permiso en ESTA categoría
                                if (_puedeVotarEnCategoriaActual()) ...[
                                  if (widget.estadoEvento == 'ACTIVO' || widget.estadoEvento == 'FINALIZADO' || widget.estadoEvento == 'TERMINADO') 
                                    const SizedBox(width: 8),
                                  Builder(builder: (context) {
                                    final int idUsuario = SessionManager.idUsuario ?? -1;
                                    
                                    final rawParticipantes = p['participantes'];
                                    final List<dynamic> participantes = (rawParticipantes is List) ? rawParticipantes : [];

                                    final bool esSuPropio = participantes.any((part) {
                                      if (part is Map) {
                                        return part['idUsuario']?.toString() == idUsuario.toString() ||
                                               part['id']?.toString() == idUsuario.toString();
                                      }
                                      return part?.toString() == idUsuario.toString();
                                    });

                                    // FUSIÓN: El botón se bloquea si es su propio proyecto O si ya ha votado (lo de Laura)
                                    final bool bloqueadoPorAutovoto = esSuPropio && !_permiteAutovoto;
                                    final bool yaHaVotado = yaVotado; // Esta es la variable de Laura
                                    final bool esPausada = _votacionSeleccionada?.estado == 'PAUSADA';
                                    final bool todosVotosRankingGastados = _votacionSeleccionada?.tipoMecanica == 'RANKING' && _proyectosVotadosIds.length >= 3;
                                    final bool botonDeshabilitado = bloqueadoPorAutovoto || yaHaVotado || esPausada || todosVotosRankingGastados;

                                    return Tooltip(
                                      message: esPausada ? 'La votación está en pausa' : (yaHaVotado 
                                          ? 'Ya has emitido tu voto' 
                                          : (bloqueadoPorAutovoto ? 'No puedes votar tu propio proyecto' : (todosVotosRankingGastados ? 'Ya has asignado el 1º, 2º y 3º puesto' : ''))),
                                      child: ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: esPausada ? Colors.orange : (yaHaVotado ? Colors.green : (bloqueadoPorAutovoto ? Colors.grey.shade400 : (todosVotosRankingGastados ? Colors.grey.shade400 : Colors.blue.shade600))),
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
                                        ),
                                        onPressed: botonDeshabilitado ? null : () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) {
                                                int parsedId = 0;
                                                if (p['id'] is int) {
                                                  parsedId = p['id'];
                                                } else if (p['id'] != null) {
                                                  parsedId = int.tryParse(p['id'].toString()) ?? 0;
                                                }
                                                return PanelEvaluacionScreen(
                                                  idProyecto: parsedId,
                                                  idEvento: widget.idEvento,
                                                  idVotacion: _votacionSeleccionada!.id,
                                                  tituloProyecto: p['titulo'] ?? 'Sin título',
                                                  descripcionProyecto: p['descripcion'] ?? 'Sin descripción',
                                                );
                                              },
                                            ),
                                          ).then((_) {
                                            _cargarProyectosVotados();
                                            _cargarVotaciones();
                                          });
                                        },
                                        icon: Icon(esPausada ? Icons.ac_unit : (yaHaVotado ? Icons.check_circle : (bloqueadoPorAutovoto ? Icons.lock : (todosVotosRankingGastados ? Icons.lock_clock : Icons.how_to_vote))), size: 18),
                                        label: Text(esPausada ? 'Votación congelada' : (yaHaVotado ? 'Ya ha votado' : (bloqueadoPorAutovoto ? 'Bloqueado' : (todosVotosRankingGastados ? 'Votos Agotados' : 'Votar')))),
                                      ),
                                    );
                                  }),                 
                                ] else if (mostrarInterfaz && _votacionSeleccionada != null) ...[
                                  // Si tiene la interfaz abierta pero no puede votar en esta categoría concreta
                                  if (widget.estadoEvento == 'ACTIVO' || widget.estadoEvento == 'FINALIZADO' || widget.estadoEvento == 'TERMINADO') 
                                    const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade100,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: Colors.grey.shade300)
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.lock_outline, color: Colors.grey.shade600, size: 18),
                                        const SizedBox(width: 6),
                                        Text('No autorizado', style: TextStyle(color: Colors.grey.shade700, fontSize: 13, fontWeight: FontWeight.bold))
                                      ],
                                    ),
                                  )
                                ]
                              ],
                            ),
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