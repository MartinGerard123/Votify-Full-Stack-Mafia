import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/evento_service.dart';
import '../widgets/modal_asignar_usuario.dart';
import '../widgets/componente_rol_usuario.dart';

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
  
  // Variables de Estado
  DateTime? _fechaInicio;
  DateTime? _fechaFin;
  bool _permitirAutovoto = false;
  bool _votacionAnonima = false;
  bool _comentariosObligatorios = false;
  bool _restringirDominio = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _cargarDatosEvento();
  }

  Future<void> _cargarDatosEvento() async {
    final data = await _supabase
        .from('evento')
        .select()
        .eq('id_evento', widget.idEvento)
        .single();
    
    setState(() {
      _nombreController.text = data['nombre'] ?? '';
      _descripcionController.text = data['descripcion'] ?? '';
      
      if (data['fecha_inicio_votacion'] != null) {
        _fechaInicio = DateTime.parse(data['fecha_inicio_votacion']);
      }
      if (data['fecha_fin_votacion'] != null) {
        _fechaFin = DateTime.parse(data['fecha_fin_votacion']);
      }
      // Si tienes estas columnas en tu base de datos, cárgalas aquí:
      // _permitirAutovoto = data['permitir_autovoto'] ?? false;
    });
  }

  Future<void> _seleccionarFecha(BuildContext context, bool esInicio) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null) {
      setState(() {
        if (esInicio) _fechaInicio = picked; else _fechaFin = picked;
      });
    }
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
        title: Text('Configuración: ${_nombreController.text}', 
          style: const TextStyle(color: Colors.black, fontSize: 18)),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.blue,
          unselectedLabelColor: Colors.grey,
          tabs: const [Tab(text: 'General'), Tab(text: 'Reglas'), Tab(text: 'Usuarios')],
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

  // --- TAB 1: GENERAL (Nombre, Descripción, Fechas) ---
  Widget _buildTabGeneral() {
    return SingleChildScrollView(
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
                    decoration: const InputDecoration(labelText: 'Descripción del Evento', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 20),
                  const Text("Fechas de votación", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _seleccionarFecha(context, true),
                          icon: const Icon(Icons.calendar_today, size: 16),
                          label: Text(_fechaInicio == null ? 'Inicio' : '${_fechaInicio!.day}/${_fechaInicio!.month}/${_fechaInicio!.year}'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _seleccionarFecha(context, false),
                          icon: const Icon(Icons.calendar_today, size: 16),
                          label: Text(_fechaFin == null ? 'Fin' : '${_fechaFin!.day}/${_fechaFin!.month}/${_fechaFin!.year}'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          _buildBotonesAccion(_guardarCambiosGeneral),
        ],
      ),
    );
  }

  // --- TAB 2: REGLAS ---
  Widget _buildTabReglas() {
    return Column(
      children: [
        Expanded(
          child: ListView(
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
                subtitle: const Text('Oculta el nombre de los votantes.'),
                value: _votacionAnonima,
                onChanged: (val) => setState(() => _votacionAnonima = val),
              ),
              SwitchListTile(
                title: const Text('Comentarios obligatorios'),
                value: _comentariosObligatorios,
                onChanged: (val) => setState(() => _comentariosObligatorios = val),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(24.0),
          child: _buildBotonesAccion(() => print("Guardando reglas...")),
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
                
                return Container(
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: SingleChildScrollView(
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Nombre')),
                        DataColumn(label: Text('Rol')),
                        DataColumn(label: Text('Eliminar')),
                      ],
                      rows: participantes.map((p) => DataRow(cells: [
                        DataCell(Text(p['usuario']['nombre'] ?? 'Invitado')),
                        // Usamos tu componente de Rol
                        DataCell(ComponenteRolUsuario(idParticipante: p['id_participante'], rolActual: p['rol'])),
                        // Busca esta línea dentro de tu DataTable:
                          DataCell(IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () {
                              // CAMBIA ESTO:
                              // _quitarParticipante(p['id_participante']); 
                              
                              // POR ESTO:
                              final nombre = p['usuario']['nombre'] ?? 'este usuario';
                              _confirmarBorradoUsuario(p['id_participante'], nombre);
                            },
                          )),
                      ])).toList(),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- WIDGET REUTILIZABLE: BOTONES GUARDAR/DESCARTAR ---
  Widget _buildBotonesAccion(VoidCallback onGuardar) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context), 
          child: const Text('Descartar Cambios')
        ),
        const SizedBox(width: 15),
        ElevatedButton(
          onPressed: onGuardar,
          style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
          child: const Text('Guardar Cambios'),
        ),
      ],
    );
  }

  // --- LÓGICA ---
  Future<void> _guardarCambiosGeneral() async {
    try {
      await _supabase.from('evento').update({
        'nombre': _nombreController.text,
        'descripcion': _descripcionController.text,
        'fecha_inicio_votacion': _fechaInicio?.toIso8601String(),
        'fecha_fin_votacion': _fechaFin?.toIso8601String(),
      }).eq('id_evento', widget.idEvento);
      
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Guardado correctamente')));
    } catch (e) {
      print(e);
    }
  }

  Future<void> _quitarParticipante(int id) async {
    try {
      await _supabase.from('participante_evento').delete().eq('id_participante', id);
      
      // Refrescamos la pantalla para que el usuario desaparezca de la tabla
      setState(() {}); 

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Participante eliminado'), duration: Duration(seconds: 1)),
        );
      }
    } catch (e) {
      print('Error al borrar: $e');
    }
  }

  void _mostrarModalAsignar(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: MediaQuery.of(context).viewInsets,
        child: ModalAsignarUsuario(idEvento: widget.idEvento),
      ),
    ).then((_) => setState(() {}));
  }

  void _confirmarBorradoUsuario(int idParticipante, String nombreUsuario) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('¿Eliminar participante?'),
          content: Text('Estás a punto de quitar a $nombreUsuario del evento. ¿Estás seguro?'),
          actions: [
            // Botón de Cancelar
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            // Botón de Eliminar (Rojo)
            TextButton(
              onPressed: () async {
                Navigator.pop(context); // Cierra el mensaje
                await _quitarParticipante(idParticipante); // Llama a la función de borrar
              },
              child: const Text(
                'Eliminar',
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }
}