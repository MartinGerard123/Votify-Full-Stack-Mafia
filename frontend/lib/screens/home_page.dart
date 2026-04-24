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
import 'VerComentariosScreen.dart';
import 'RegistrarCompetidorScreen.dart';
import 'AsociarEventoScreen.dart';
import 'profile_screen.dart'; // Importamos la nueva pantalla

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _eventoService = EventoService(); 
  final TextEditingController _searchController = TextEditingController();
  late Future<List<EventoDTO>> _futureEventos;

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
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Gestión de Eventos', 
                        style: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.bold)),
                      const Text('Gestiona y monitoriza tus votaciones'),
                    ],
                  ),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const RankingScreen(), 
                            ),
                          );
                        },
                        icon: const Icon(Icons.emoji_events, color: Colors.orange),
                        label: const Text('Ver Rankings'),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.blue), 
                        ),
                      ),
                      
                        const SizedBox(width: 16),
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
            ),
          ),
        ],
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
                Text("Error: ${snapshot.error}"),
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
        final List<EventoDTO> eventosFiltrados = eventos.where((evento) {
          return evento.nombre.toLowerCase().contains(textoBusqueda);
        }).toList();

        if (eventosFiltrados.isEmpty) {
          return Center(child: Text(textoBusqueda.isEmpty ? "No hay eventos en la base de datos." : "No se encontraron eventos con ese nombre."));
        }

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.black12),
          ),
          child: SingleChildScrollView(
            child: DataTable(
              columns: const [
                DataColumn(label: Text('Nombre')),
                DataColumn(label: Text('Estado')),
                DataColumn(label: Text('Acciones')),
              ],
              rows: eventosFiltrados.map((evento) => DataRow(cells: [
                DataCell(Text(evento.nombre)),
                DataCell(_buildBadgeEstado(evento.estado)),
                DataCell(Row(
                  children: [
                    // 🔥 CAMBIO PRINCIPAL: Ahora entra Jurado Y Participante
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
                              ),
                            ),
                          );
                        },
                      ),

                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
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
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _confirmarBorrado(context, evento.id),
                      ),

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
                            );
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.comment, color: Colors.purple),
                          tooltip: 'Ver Comentarios',
                          onPressed: () {
                            Navigator.push(
                            context,
                             MaterialPageRoute(
                              builder: (context) => VerComentariosScreen(
                              idProyecto: evento.id,
                              tituloProyecto: evento.nombre,
                              ),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.group_add, color: Colors.teal),
                        tooltip: 'Unirse a Proyecto',
                        onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const RegistrarCompetidorScreen(),
                          ),
                        );
                      },
                    ),
                      IconButton(
                        icon: const Icon(Icons.event_available, color: Colors.orange),
                        tooltip: 'Unirse a Evento',
                        onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const AsociarEventoScreen(),
                              ),
                            );
                          },
                      ),
                  ],
                )),
              ])).toList(),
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
              try {
                await _eventoService.eliminarEvento(id);
                if (context.mounted) {
                  Navigator.pop(ctx);
                  setState(() {
                    _futureEventos = _eventoService.obtenerTodos();
                  });
                }
              } catch (e) {
                if (context.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error al eliminar: $e')),
                  );
                }
              }
            }, 
            child: const Text('Eliminar', style: TextStyle(color: Colors.red))
          ),
        ],
      ),
    );
  }
}