import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'edit_event_screen.dart';
import 'proyectos_evento_screen.dart';
import '../services/session_manager.dart';
import '../widgets/modal_crear_evento.dart';
import '../services/evento_service.dart';
import '../models/EventoDTO.dart';
import 'RankingScreen.dart'; 
import 'RegistrarProyectoScreen.dart';
import 'RegistrarCompetidorScreen.dart';
import 'AsociarEventoScreen.dart';
import 'profile_screen.dart'; // Importamos la nueva pantalla
import 'panel_progreso_screen.dart';


class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _eventoService = EventoService(); 
  final TextEditingController _searchController = TextEditingController();
  late Future<List<EventoDTO>> _futureEventos;
  int? _sortColumnIndex;
  bool _sortAscending = true;
  int _tabSeleccionada = 0; // 0 = Mis Eventos, 1 = Disponibles

  @override
  void initState() {
    super.initState();
    _futureEventos = _eventoService.obtenerTodos();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F4F8), 
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: 30,
                      runSpacing: 10,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Gestión de Eventos', 
                              style: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.bold)),
                            const Text('Gestiona y monitoriza tus votaciones'),
                          ],
                        ),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildTabButton('Mis Eventos', 0),
                              _buildTabButton('Disponibles', 1),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                        
                        ElevatedButton.icon(
                          onPressed: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (context) => Padding(
                                padding: MediaQuery.of(context).viewInsets,
                                child: const ModalCrearEvento(),
                              ),
                            ).then((_) {
                              setState(() {
                                _futureEventos = _eventoService.obtenerTodos();
                              });
                            });
                          },
                          icon: const Icon(Icons.add),
                          label: const Text('Crear Nuevo Evento'),
                        ),
                    ],
                  )
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: _buildTablaEventos(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 70,
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 2, offset: Offset(0, 2))],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          const Icon(Icons.how_to_vote, color: Colors.blue, size: 35),
          const SizedBox(width: 10),
          Text('Votify', style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.bold)),
          const Spacer(),
          SizedBox(
            width: 300,
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
            setState(() {});
              },
              decoration: InputDecoration(
                hintText: 'Buscar eventos...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),
          const SizedBox(width: 20),
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              ).then((_) {
                // Recargamos la cabecera por si el usuario cambió su nombre o foto
                setState(() {});
              });
            },
            child: CircleAvatar(
              radius: 20,
              backgroundColor: Colors.blue.shade100,
              backgroundImage: SessionManager.avatarUrl != null && SessionManager.avatarUrl!.isNotEmpty
                  ? NetworkImage(SessionManager.avatarUrl!)
                  : const NetworkImage('https://ui-avatars.com/api/?name=User&background=random'),
              onBackgroundImageError: (error, stackTrace) {
                // Silently handle image load errors to prevent app freeze
              },
              child: SessionManager.avatarUrl == null || SessionManager.avatarUrl!.isEmpty 
                ? const Icon(Icons.person, color: Colors.blue) 
                : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(String title, int index) {
    final isSelected = _tabSeleccionada == index;
    return InkWell(
      onTap: () => setState(() => _tabSeleccionada = index),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          boxShadow: isSelected 
            ? [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))]
            : [],
        ),
        child: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.blue.shade700 : Colors.black54,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildTablaEventos() {
    return FutureBuilder<List<EventoDTO>>(
      future: _futureEventos,
      builder: (context, AsyncSnapshot<List<EventoDTO>> snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 40),
                Text("El servicio no está disponible en este momento, inténtelo de nuevo más tarde.", style: TextStyle(color: Colors.black54, fontSize: 14), textAlign: TextAlign.center),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _futureEventos = _eventoService.obtenerTodos();
                    });
                  },
                  child: const Text("Reintentar"),
                )
              ],
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 10),
                Text("Cargando eventos..."),
              ],
            ),
          );
        }
        
        final List<EventoDTO> eventos = snapshot.data ?? [];

        final String textoBusqueda = _searchController.text.toLowerCase();
        final List<EventoDTO> eventosPorTab = eventos.where((e) {
          final String rol = (e.rolUsuario ?? 'NO_INSCRITO').toUpperCase();
          final bool inscrito = rol != 'NO_INSCRITO';
          return _tabSeleccionada == 0 ? inscrito : !inscrito;
        }).toList();

        final List<EventoDTO> eventosFiltrados = eventosPorTab.where((evento) {
          return evento.nombre.toLowerCase().contains(textoBusqueda);
        }).toList();

        if (eventosFiltrados.isEmpty) {
          if (textoBusqueda.isNotEmpty) {
            return const Center(child: Text("No se encontraron eventos con ese nombre."));
          } else if (_tabSeleccionada == 0) {
            return const Center(child: Text("No estás inscrito en ningún evento actualmente."));
          } else {
            return const Center(child: Text("No hay eventos nuevos disponibles para unirse."));
          }
        }

        // Ordenamos la lista filtrada si hay alguna columna seleccionada
        if (_sortColumnIndex != null) {
          eventosFiltrados.sort((a, b) {
            int result;
            switch (_sortColumnIndex) {
              case 0: // Nombre
                result = a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());
                break;
              case 1: // Mi Rol
                result = (a.rolUsuario ?? 'PUBLICO').compareTo(b.rolUsuario ?? 'PUBLICO');
                break;
              case 2: // Estado
                result = (a.estado ?? 'CREADO').compareTo(b.estado ?? 'CREADO');
                break;
              default:
                result = 0;
            }
            return _sortAscending ? result : -result;
          });
        }

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.black12),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: SingleChildScrollView(
              child: DataTable(
                headingRowColor: MaterialStateProperty.all(Colors.grey.shade100),
                headingTextStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87, fontSize: 15),
                dividerThickness: 1.5,
              sortColumnIndex: _sortColumnIndex,
              sortAscending: _sortAscending,
              columns: [
                DataColumn(
                  label: const Text('Nombre'),
                  onSort: (columnIndex, ascending) {
                    setState(() { _sortColumnIndex = columnIndex; _sortAscending = ascending; });
                  },
                ),
                DataColumn(
                  label: const Text('Mi Rol'),
                  onSort: (columnIndex, ascending) {
                    setState(() { _sortColumnIndex = columnIndex; _sortAscending = ascending; });
                  },
                ),
                DataColumn(
                  label: const Text('Estado'),
                  onSort: (columnIndex, ascending) {
                    setState(() { _sortColumnIndex = columnIndex; _sortAscending = ascending; });
                  },
                ),
                const DataColumn(label: Text('Acciones')),
              ],
              rows: eventosFiltrados.map((evento) => DataRow(cells: [
                DataCell(Text(evento.nombre)),
                DataCell(Text(evento.rolUsuario ?? 'NO INSCRITO', style: const TextStyle(fontWeight: FontWeight.bold))),
                DataCell(_buildBadgeEstado(evento.estado)),
                DataCell(Row(
                  children: _buildAccionesPorRol(evento, context),
                )),
              ])).toList(),
            ),
          ),
          ),
        );
      },
    );
  }

  Widget _buildBadgeEstado(String? estado) {
    Color bgColor;
    Color textColor;

    switch (estado) {
      case 'ACTIVO':
        bgColor = Colors.green.withOpacity(0.2);
        textColor = Colors.green;
        break;
      case 'FINALIZADO':
      case 'TERMINADO':
        bgColor = Colors.red.withOpacity(0.2);
        textColor = Colors.red;
        break;
      default:
        bgColor = Colors.grey.withOpacity(0.2);
        textColor = Colors.black87;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(estado ?? 'CREADO', 
        style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
    );
  }

  List<Widget> _buildAccionesPorRol(EventoDTO evento, BuildContext context) {
    // 0. Determinar si el usuario está inscrito o no
    // Cambiamos el fallback de 'PUBLICO' a 'NO_INSCRITO' para distinguir
    final String rol = (evento.rolUsuario ?? 'NO_INSCRITO').toUpperCase(); 

    List<Widget> acciones = [];

    // Botón de Rankings: Organizador ve en ACTIVO/FINALIZADO. Otros solo en FINALIZADO.
    bool mostrarRanking = false;
    if (rol == 'ORGANIZADOR') {
      mostrarRanking = (evento.estado == 'ACTIVO' || evento.estado == 'FINALIZADO' || evento.estado == 'TERMINADO');
    } else {
      mostrarRanking = (evento.estado == 'FINALIZADO' || evento.estado == 'TERMINADO');
    }

    if (mostrarRanking) {
      acciones.add(
        IconButton(
          icon: const Icon(Icons.emoji_events, color: Colors.orange),
          tooltip: 'Ver Rankings',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => RankingScreen(
                  idEvento: evento.id,
                  nombreEvento: evento.nombre,
                  rolUsuario: rol,
                ),
              ),
            );
          },
        ),
      );
    }

    // 1. Acciones de Auto-inscripción (SOLO para 'NO_INSCRITO')
    if (rol == 'NO_INSCRITO') {
      if (evento.estado != 'FINALIZADO' && evento.estado != 'TERMINADO') {
        acciones.add(
          IconButton(
            icon: const Icon(Icons.person_add, color: Colors.green),
            tooltip: 'Unirse al Evento (Público)',
            onPressed: () => _inscribirseComoPublico(context, evento.id),
          ),
        );

        acciones.add(
          IconButton(
            icon: const Icon(Icons.add_box, color: Colors.blue),
            tooltip: 'Registrar Proyecto',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => RegistrarProyectoScreen(
                    idEvento: evento.id,
                    nombreEvento: evento.nombre,
                  ),
                ),
              ).then((_) {
                // Recargar eventos tras posible inscripción
                setState(() {
                  _futureEventos = _eventoService.obtenerTodos();
                });
              });
            },
          ),
        );
      } else {
        // Mostrar candado cuando el evento ya empezó/terminó y no te puedes inscribir
        acciones.add(
          const Tooltip(
            message: 'Inscripciones cerradas',
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.0),
              child: Icon(Icons.lock_outline, color: Colors.grey),
            ),
          ),
        );
      }
    }

    // 2. Acciones de visualización de proyectos (SOLO INSCRITOS)
    if (rol != 'NO_INSCRITO') {
      if (rol == 'ORGANIZADOR') {
        // El Organizador no vota. Solo ve un ojo para consultar los proyectos
        acciones.add(
          IconButton(
            icon: const Icon(Icons.visibility, color: Colors.green),
            tooltip: 'Ver Proyectos',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ProyectosEventoScreen(
                    idEvento: evento.id, 
                    nombreEvento: evento.nombre,
                    estadoEvento: evento.estado ?? 'CREADO',
                    rolUsuario: rol,
                  ),
                ),
              );
            },
          ),
        );
      } else {
        // Lógica para JURADO, PARTICIPANTE y PÚBLICO
        // Comprobamos si la votación está activa validando las fechas
        bool votacionActiva = false;
        if (evento.fechaInicioVotacion != null && evento.fechaFinVotacion != null) {
          final ahora = DateTime.now();
          votacionActiva = ahora.isAfter(evento.fechaInicioVotacion!) && ahora.isBefore(evento.fechaFinVotacion!);
        }

        // El Jurado y Participante siempre ven el botón de votar. El Público SOLO si la votación está activa.
        bool puedeVotar = (rol != 'PUBLICO') || votacionActiva;

        if (puedeVotar) {
          acciones.add(
            IconButton(
              icon: const Icon(Icons.how_to_vote, color: Colors.green),
              tooltip: 'Ver Proyectos y Votar',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ProyectosEventoScreen(
                      idEvento: evento.id, 
                      nombreEvento: evento.nombre,
                      estadoEvento: evento.estado ?? 'CREADO',
                      rolUsuario: rol,
                    ),
                  ),
                );
              },
            ),
          );
        } else {
          // Público con votación cerrada (Solo mira, no vota)
          acciones.add(
            IconButton(
              icon: const Icon(Icons.visibility, color: Colors.grey),
              tooltip: 'Ver Proyectos (Votación Cerrada)',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ProyectosEventoScreen(
                      idEvento: evento.id, 
                      nombreEvento: evento.nombre,
                      estadoEvento: evento.estado ?? 'CREADO',
                      rolUsuario: rol,
                    ),
                  ),
                );
              },
            ),
          );
        }
      }
    }

    // 3. Acciones específicas del ORGANIZADOR
    if (rol == 'ORGANIZADOR') {
      acciones.add(
        IconButton(
          icon: const Icon(Icons.bar_chart, color: Colors.purple),
          tooltip: 'Panel de Progreso',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => PanelProgresoScreen(
                  idEvento: evento.id,
                  nombreEvento: evento.nombre,
                ),
              ),
            );
          },
        ),
      );
      
      acciones.add(
        IconButton(
          icon: const Icon(Icons.edit, color: Colors.blue),
          tooltip: 'Editar Evento y Participantes',
          onPressed: () { 
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => EditEventScreen(idEvento: evento.id),
              ),
            ).then((_) {
              setState(() {
                _futureEventos = _eventoService.obtenerTodos();
              });
            }); 
          },
        ),
      );
      
      // Solo se puede borrar el evento si está en fase de creación
      if (evento.estado != 'FINALIZADO' && evento.estado != 'TERMINADO') {
        acciones.add(
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            tooltip: 'Eliminar Evento',
            onPressed: () => _confirmarBorrado(context, evento.id),
          ),
        );
      }
    }

    // 4. Acciones específicas del PARTICIPANTE (Solo si ya está inscrito como tal)
    if (rol == 'PARTICIPANTE' && evento.estado == 'CREADO') {
      // Un participante podría registrar MÁS de un proyecto, si la regla de negocio lo permite.
      // Si no, podríamos quitar esto, pero por ahora lo dejamos restringido a estado CREADO.
      acciones.add(
        IconButton(
          icon: const Icon(Icons.add_box, color: Colors.blue),
          tooltip: 'Registrar Otro Proyecto',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => RegistrarProyectoScreen(
                  idEvento: evento.id,
                  nombreEvento: evento.nombre,
                ),
              ),
            );
          },
        ),
      );
    }

    return acciones;
  }

  void _inscribirseComoPublico(BuildContext context, int idEvento) async {
    try {
      // Llamada al endpoint para registrarse como asistente
      await _eventoService.unirseEvento(idEvento);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Te has unido al evento con éxito!'), backgroundColor: Colors.green),
        );
        setState(() {
          _futureEventos = _eventoService.obtenerTodos();
        });
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al inscribirse: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _confirmarBorrado(BuildContext context, int id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Borrar evento?'),
        content: const Text('Esta acción es permanente.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          TextButton(
            onPressed: () async {
              final scaffoldMessenger = ScaffoldMessenger.of(context);
              Navigator.pop(ctx);
              try {
                await _eventoService.eliminarEvento(id);
                setState(() {
                  _futureEventos = _eventoService.obtenerTodos();
                });
                scaffoldMessenger.showSnackBar(
                  const SnackBar(content: Text('Evento eliminado exitosamente')),
                );
              } catch (e) {
                scaffoldMessenger.showSnackBar(
                  SnackBar(content: Text('Error al eliminar: $e'), backgroundColor: Colors.red),
                );
              }
            }, 
            child: const Text('Eliminar', style: TextStyle(color: Colors.red))
          ),
        ],
      ),
    );
  }
}

