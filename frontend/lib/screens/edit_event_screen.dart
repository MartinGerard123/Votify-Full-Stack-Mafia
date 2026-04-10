import 'package:flutter/material.dart';
import 'package:frontend/widgets/modal_asignar_usuario.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/evento_service.dart';
// Importa tus widgets de modales (ajusta la ruta según tu carpeta)
// import '../widgets/modal_asignar_usuario.dart';

class EditEventScreen extends StatefulWidget {
  final int idEvento;
  const EditEventScreen({super.key, required this.idEvento});

  @override
  State<EditEventScreen> createState() => _EditEventScreenState();
}

class _EditEventScreenState extends State<EditEventScreen> with TickerProviderStateMixin {
  final _supabase = Supabase.instance.client;
  final _eventoService = EventoService();
  
  late TabController _tabController;
  
  // Controladores de texto
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _descripcionController = TextEditingController();
  
  // Variables para los switches (Reglas)
  bool _permitirAutovoto = false;
  bool _votacionAnonima = false;
  bool _comentariosObligatorios = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _cargarDatosEvento();
  }

  // Función para cargar los datos iniciales desde Supabase
  Future<void> _cargarDatosEvento() async {
    final data = await _supabase
        .from('evento')
        .select()
        .eq('id_evento', widget.idEvento)
        .single();
    
    setState(() {
      _nombreController.text = data['nombre'] ?? '';
      _descripcionController.text = data['descripcion'] ?? '';
      // Aquí podrías cargar los estados de los switches si existieran en tu DB
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nombreController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F4F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, size: 32, color: Colors.blue),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Configuración del Evento', 
              style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black)),
            Text('ID: ${widget.idEvento}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.blue,
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(text: 'General'),
            Tab(text: 'Reglas'),
            Tab(text: 'Usuarios y Roles'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTabGeneral(),
          _buildTabReglas(),
          _buildTabUsuarios(),
        ],
      ),
    );
  }

  // --- TAB 1: GENERAL ---
  Widget _buildTabGeneral() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        children: [
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Datos Principales', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _nombreController,
                    decoration: const InputDecoration(labelText: 'Nombre del Evento', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _descripcionController,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Descripción', border: OutlineInputBorder()),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: _guardarCambiosGeneral,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                child: const Text('Guardar Cambios'),
              ),
            ],
          )
        ],
      ),
    );
  }

  // --- TAB 2: REGLAS ---
  Widget _buildTabReglas() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        SwitchListTile(
          title: const Text('Permitir autovotación'),
          subtitle: const Text('Los participantes pueden votar por su propio proyecto.'),
          value: _permitirAutovoto,
          onChanged: (val) => setState(() => _permitirAutovoto = val),
        ),
        SwitchListTile(
          title: const Text('Votación anónima'),
          subtitle: const Text('Los nombres de los votantes no serán visibles.'),
          value: _votacionAnonima,
          onChanged: (val) => setState(() => _votacionAnonima = val),
        ),
        SwitchListTile(
          title: const Text('Comentarios obligatorios'),
          subtitle: const Text('Exige una justificación antes de emitir el voto.'),
          value: _comentariosObligatorios,
          onChanged: (val) => setState(() => _comentariosObligatorios = val),
        ),
      ],
    );
  }

  // --- TAB 3: USUARIOS ---
  Widget _buildTabUsuarios() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Participantes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ElevatedButton.icon(
                onPressed: () => _mostrarModalAsignar(context),
                icon: const Icon(Icons.person_add),
                label: const Text('Asignar Usuario'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: FutureBuilder(
              future: _supabase.from('participante_evento').select('*, usuario(nombre, email)').eq('id_evento', widget.idEvento),
              builder: (context, AsyncSnapshot snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final participantes = snapshot.data as List<dynamic>;
                
                return SingleChildScrollView(
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Nombre')),
                      DataColumn(label: Text('Rol')),
                      DataColumn(label: Text('Acciones')),
                    ],
                    rows: participantes.map((p) => DataRow(cells: [
                      DataCell(Text(p['usuario']['nombre'] ?? 'Invitado')),
                      DataCell(Text(p['rol'])),
                      DataCell(IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _quitarParticipante(p['id_participante']),
                      )),
                    ])).toList(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- LÓGICA DE ACCIONES ---

  Future<void> _guardarCambiosGeneral() async {
    try {
      await _supabase.from('evento').update({
        'nombre': _nombreController.text,
        'descripcion': _descripcionController.text,
      }).eq('id_evento', widget.idEvento);
      
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Evento actualizado')));
    } catch (e) {
      print(e);
    }
  }

  Future<void> _quitarParticipante(int idParticipante) async {
    await _supabase.from('participante_evento').delete().eq('id_participante', idParticipante);
    setState(() {}); // Recargar tabla
  }

  void _mostrarModalAsignar(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: MediaQuery.of(context).viewInsets, // Evita que el teclado tape el modal
        child: ModalAsignarUsuario(idEvento: widget.idEvento),
      ),
    ).then((_) => setState(() {})); // Refresca la tabla al cerrar el modal
  }
}