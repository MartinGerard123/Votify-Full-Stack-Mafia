import 'package:flutter/material.dart';
import '../services/evento_service.dart';
import '../models/EventoDTO.dart';
import '../models/ParticipanteDTO.dart';
import '../widgets/modal_asignar_usuario.dart';
import '../widgets/componente_rol_usuario.dart';

class EditEventScreen extends StatefulWidget {
  final int idEvento;
  const EditEventScreen({super.key, required this.idEvento});

  @override
  State<EditEventScreen> createState() => _EditEventScreenState();
}

class _EditEventScreenState extends State<EditEventScreen> with TickerProviderStateMixin {
  final _eventoService = EventoService();
  
  late TabController _tabController;
  
  // Controladores de texto
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _descripcionController = TextEditingController();
  
  // FocusNodes para detectar cuándo el usuario deja de escribir y autoguardar
  final FocusNode _nombreFocus = FocusNode();
  final FocusNode _descripcionFocus = FocusNode();
  
  // Variables de Estado
  DateTime? _fechaInicio;
  DateTime? _fechaFin;
  bool _permitirAutovoto = false;
  bool _votacionAnonima = false;
  bool _comentariosObligatorios = false;

  // Para cargar participantes bajo demanda
  Future<List<ParticipanteDTO>>? _futureParticipantes;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _cargarDatosEvento();
    
    // Listeners para autoguardar cuando el campo de texto pierde el foco
    _nombreFocus.addListener(() {
      if (!_nombreFocus.hasFocus) _guardarCambiosGeneral();
    });
    _descripcionFocus.addListener(() {
      if (!_descripcionFocus.hasFocus) _guardarCambiosGeneral();
    });
  }

  Future<void> _cargarDatosEvento() async {
    try {
      final eventos = await _eventoService.obtenerTodos();
      final evento = eventos.firstWhere(
        (e) => e.id == widget.idEvento, 
        orElse: () => EventoDTO(id: 0, nombre: 'No encontrado')
      );
      
      setState(() {
        _nombreController.text = evento.nombre;
        _descripcionController.text = evento.descripcion ?? '';
        _fechaInicio = evento.fechaInicioVotacion;
        _fechaFin = evento.fechaFinVotacion;
      });
    } catch (e) {
      print('Error cargando evento: $e');
    }
  }

  Future<void> _seleccionarFecha(BuildContext context, bool esInicio) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: (esInicio ? _fechaInicio : _fechaFin) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    
    if (picked != null && mounted) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime((esInicio ? _fechaInicio : _fechaFin) ?? DateTime.now()),
        // Forzar formato 24 horas
        builder: (BuildContext context, Widget? child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          );
        },
      );
      
      if (pickedTime != null) {
        final dateTimeCompleto = DateTime(
          picked.year, picked.month, picked.day,
          pickedTime.hour, pickedTime.minute,
        );
        setState(() {
          if (esInicio) _fechaInicio = dateTimeCompleto; else _fechaFin = dateTimeCompleto;
        });
        _guardarCambiosGeneral(); // Autoguardar al cambiar fecha y hora
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nombreController.dispose();
    _descripcionController.dispose();
    _nombreFocus.dispose();
    _descripcionFocus.dispose();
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
          tabs: const [
          Tab(text: 'General'),
          Tab(text: 'Reglas'),
          Tab(text: 'Usuarios'),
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
                    focusNode: _nombreFocus,
                    decoration: const InputDecoration(labelText: 'Nombre del Evento', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _descripcionController,
                    focusNode: _descripcionFocus,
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
                          label: Text(_fechaInicio == null 
                            ? 'Inicio' 
                            : '${_fechaInicio!.day.toString().padLeft(2, '0')}/${_fechaInicio!.month.toString().padLeft(2, '0')}/${_fechaInicio!.year} ${_fechaInicio!.hour.toString().padLeft(2, '0')}:${_fechaInicio!.minute.toString().padLeft(2, '0')}'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _seleccionarFecha(context, false),
                          icon: const Icon(Icons.calendar_today, size: 16),
                          label: Text(_fechaFin == null 
                            ? 'Fin' 
                            : '${_fechaFin!.day.toString().padLeft(2, '0')}/${_fechaFin!.month.toString().padLeft(2, '0')}/${_fechaFin!.year} ${_fechaFin!.hour.toString().padLeft(2, '0')}:${_fechaFin!.minute.toString().padLeft(2, '0')}'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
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
                onChanged: (val) {
                  setState(() => _permitirAutovoto = val);
                  _guardarCambiosReglas();
                },
              ),
              SwitchListTile(
                title: const Text('Votación anónima'),
                subtitle: const Text('Oculta el nombre de los votantes.'),
                value: _votacionAnonima,
                onChanged: (val) {
                  setState(() => _votacionAnonima = val);
                  _guardarCambiosReglas();
                },
              ),
              SwitchListTile(
                title: const Text('Comentarios obligatorios'),
                value: _comentariosObligatorios,
                onChanged: (val) {
                  setState(() => _comentariosObligatorios = val);
                  _guardarCambiosReglas();
                },
              ),
            ],
          ),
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
            child: FutureBuilder<List<ParticipanteDTO>>(
              future: _futureParticipantes,
              builder: (context, snapshot) {
                // Si aún no se ha llamado al servicio
                if (!snapshot.hasData && snapshot.connectionState == ConnectionState.none) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.people_outline, size: 48, color: Colors.grey),
                        const SizedBox(height: 16),
                        const Text('Haz clic en "Recargar" para cargar participantes'),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () {
                            setState(() {
                              _futureParticipantes = _eventoService.obtenerParticipantes(widget.idEvento);
                            });
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('Recargar'),
                        ),
                      ],
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, color: Colors.orange, size: 40),
                        const SizedBox(height: 16),
                        const Text('No se pudo cargar la lista de participantes'),
                        const SizedBox(height: 8),
                        Text('Error: ${snapshot.error}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () {
                            setState(() {
                              _futureParticipantes = _eventoService.obtenerParticipantes(widget.idEvento);
                            });
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  );
                }

                final participantes = snapshot.data ?? [];

                if (participantes.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.people_outline, size: 48, color: Colors.grey),
                        const SizedBox(height: 16),
                        const Text('No hay participantes asignados'),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () => _mostrarModalAsignar(context),
                          icon: const Icon(Icons.person_add),
                          label: const Text('Añadir Participante'),
                        ),
                      ],
                    ),
                  );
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
                        DataColumn(label: Text('Email')),
                        DataColumn(label: Text('Rol')),
                        DataColumn(label: Text('Eliminar')),
                      ],
                      rows: participantes.map((p) {
                        final nombre = p.nombreUsuario;
                        final email = p.emailUsuario;
                        final idParticipante = p.id;
                        final rol = p.rol;
                        
                        return DataRow(cells: [
                          DataCell(Text(nombre)),
                          DataCell(Text(email)),
                          DataCell(ComponenteRolUsuario(
                            idParticipante: idParticipante,
                            rolActual: rol,
                          )),
                          DataCell(
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _confirmarEliminacionParticipante(context, idParticipante, nombre),
                            ),
                          ),
                        ]);
                      }).toList(),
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

  // --- LÓGICA ---
  Future<void> _guardarCambiosGeneral() async {
    // Validación: La fecha de inicio no puede ser posterior a la de fin
    if (_fechaInicio != null && _fechaFin != null && _fechaInicio!.isAfter(_fechaFin!)) {
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error: La fecha de inicio no puede ser posterior al fin'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return; // Detenemos el autoguardado
    }

    try {
      await _eventoService.editarEvento(
        widget.idEvento,
        _nombreController.text,
        _descripcionController.text,
        null, // Estado
        _fechaInicio,
        _fechaFin,  
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars(); // Evita que se acumulen mensajes
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Guardado automáticamente'), duration: Duration(seconds: 2)),
        );
      }
    } catch (e) {
      print('Error al guardar: $e');
    }
  }

  Future<void> _guardarCambiosReglas() async {
    // TODO: Enviar al backend cuando EventoDTO y EventoService soporten estas reglas
    if (mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reglas actualizadas (Pendiente de conectar al backend)'), 
          duration: Duration(seconds: 2)
        ),
      );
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
    ).then((_) {
      // Recargar participantes después de asignar uno nuevo
      setState(() {
        _futureParticipantes = _eventoService.obtenerParticipantes(widget.idEvento);
      });
    });
  }

  void _confirmarEliminacionParticipante(BuildContext context, int idParticipante, String nombre) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar participante?'),
        content: Text('¿Estás seguro de que quieres quitar a $nombre del evento?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await _eventoService.eliminarParticipante(idParticipante);
                if (mounted) {
                  // Recargar la lista de participantes después de eliminar
                  setState(() {
                    _futureParticipantes = _eventoService.obtenerParticipantes(widget.idEvento);
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Participante eliminado')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}