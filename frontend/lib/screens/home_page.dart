import 'package:flutter/material.dart';
import 'package:frontend/screens/edit_event_screen.dart';
import 'package:frontend/widgets/modal_crear_evento.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/evento_service.dart'; 
// El import mágico para tu pantalla de Ranking
import 'package:frontend/screens/RankingScreen.dart'; 

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _supabase = Supabase.instance.client;
  final _eventoService = EventoService(); 
  final TextEditingController _searchController = TextEditingController();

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
            // --- CABECERA / NAVBAR ---
            _buildHeader(),
            
            // --- TÍTULO Y BOTONES ---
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
                  // Envolvemos los botones en un Row para ponerlos juntos
                  Row(
                    children: [
                      // --- BOTÓN VER RANKINGS ---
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
                      
                      const SizedBox(width: 16), // Espacio separador
                      
                      // --- BOTÓN CREAR EVENTO ---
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
                          ).then((_) => setState(() {})); 
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Crear Nuevo Evento'),
                      ),
                    ],
                  )
                ],
              ),
            ),

            // --- TABLA DE EVENTOS ---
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
              decoration: InputDecoration(
                hintText: 'Buscar eventos...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),
          const SizedBox(width: 20),
          const CircleAvatar(backgroundImage: NetworkImage('https://picsum.photos/200')),
        ],
      ),
    );
  }

  Widget _buildTablaEventos() {
    return FutureBuilder(
      future: _supabase.from('evento').select(), 
      builder: (context, AsyncSnapshot snapshot) {
        
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 40),
                Text("Error de Supabase: ${snapshot.error}"),
                const SizedBox(height: 10),
                ElevatedButton(onPressed: () => setState(() {}), child: const Text("Reintentar"))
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
                Text("Conectando con Supabase..."),
              ],
            ),
          );
        }
        
        final eventos = snapshot.data as List<dynamic>;

        if (eventos.isEmpty) {
          return const Center(child: Text("No hay eventos en la base de datos."));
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
              rows: eventos.map((e) => DataRow(cells: [
                DataCell(Text(e['nombre'] ?? 'Sin nombre')),
                DataCell(_buildBadgeEstado(e['estado'])), // Corregido para usar el widget que tenías abajo
                DataCell(Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => EditEventScreen(idEvento: e['id_evento']),
                          ),
                        ).then((_) => setState(() {})); 
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _confirmarBorrado(context, e['id_evento']),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: estado == 'ACTIVO' ? Colors.green.withOpacity(0.2) : Colors.grey.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(estado ?? 'CREADO', 
        style: TextStyle(color: estado == 'ACTIVO' ? Colors.green : Colors.black87, fontWeight: FontWeight.bold)),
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
              await _eventoService.eliminarEvento(id);
              if (context.mounted) Navigator.pop(ctx);
              setState(() {}); 
            }, 
            child: const Text('Eliminar', style: TextStyle(color: Colors.red))
          ),
        ],
      ),
    );
  }
}