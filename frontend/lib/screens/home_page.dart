import 'package:flutter/material.dart';
import 'package:frontend/screens/edit_event_screen.dart';
import 'package:frontend/widgets/modal_crear_evento.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
// Importa tus servicios y modelos (ajusta la ruta si el nombre de tu carpeta es distinto)
import '../services/evento_service.dart'; 

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _supabase = Supabase.instance.client;
  final _eventoService = EventoService(); // Nuestra lógica de borrar/asignar
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F4F8), // Fondo claro estándar
      body: SafeArea(
        child: Column(
          children: [
            // --- CABECERA / NAVBAR ---
            _buildHeader(),
            
            // --- TÍTULO Y BOTÓN CREAR ---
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
                  ElevatedButton.icon(
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (context) => Padding(
                          padding: MediaQuery.of(context).viewInsets, // Para que el teclado no tape el modal
                          child: const ModalCrearEvento(),
                        ),
                      ).then((_) => setState(() {})); // Para refrescar la tabla al volver
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Crear Nuevo Evento'),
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

  // Widget para la cabecera (Logo, Buscador, Usuario)
  Widget _buildHeader() {
    return Container(
      height: 70,
      decoration: BoxDecoration(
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
          // Buscador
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

  // Widget para cargar los datos de Supabase en una tabla
  Widget _buildTablaEventos() {
    return FutureBuilder(
      // IMPORTANTE: Asegúrate de que la tabla en Supabase se llame exactamente 'evento'
      future: _supabase.from('evento').select(), 
      builder: (context, AsyncSnapshot snapshot) {
        
        // 1. Si hay un error, lo mostramos en pantalla para saber qué pasa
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

        // 2. Si todavía no hay datos y no hay error, sigue cargando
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

        // 3. Si la lista llega vacía
        if (eventos.isEmpty) {
          return const Center(child: Text("No hay eventos en la base de datos."));
        }

        // 4. Si todo va bien, dibujamos la tabla (el código que ya teníamos)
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
                DataCell(Text(e['estado'] ?? 'CREADO')),
                DataCell(Row(
                  children: [
                    // --- BOTÓN EDITAR (El que ya te funciona) ---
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
                    
                    // --- BOTÓN BORRAR (El que había desaparecido) ---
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
              Navigator.pop(ctx);
              setState(() {}); // Refrescar tabla
            }, 
            child: const Text('Eliminar', style: TextStyle(color: Colors.red))
          ),
        ],
      ),
    );
  }

  void _mostrarModalCrear(BuildContext context) {
    // Aquí llamarías a tu widget de ModalCrearEvento
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Modal de creación aquí")));
  }
}