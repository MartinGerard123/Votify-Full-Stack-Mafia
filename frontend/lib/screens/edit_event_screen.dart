import 'package:flutter/material.dart';
import 'dart:async';
import '../services/evento_service.dart';
import '../services/votacion_service.dart';
import '../services/criterio_service.dart';
import '../models/EventoDTO.dart';
import '../models/ParticipanteDTO.dart';
import '../models/criterio_dto.dart';
import '../models/criterio_fila_data.dart';
import '../widgets/modal_asignar_usuario.dart';
import '../services/categoria_service.dart';

class EditEventScreen extends StatefulWidget {
  final int idEvento;
  const EditEventScreen({super.key, required this.idEvento});

  @override
  State<EditEventScreen> createState() => _EditEventScreenState();
}

class _EditEventScreenState extends State<EditEventScreen> with TickerProviderStateMixin {
  final _eventoService = EventoService();
  final _votacionService = VotacionService();
  final _categoriaService = CategoriaService();
  final _criterioService = CriterioService();
  
  late TabController _tabController;
  
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _descripcionController = TextEditingController();
  
  DateTime? _fechaInicio;
  DateTime? _fechaFin;
  DateTime? _fechaInicioVotacion;
  DateTime? _fechaFinVotacion;
  bool _permitirAutovoto = false;
  bool _votacionAnonima = false;
  bool _comentariosObligatorios = false;

  Timer? _debounce;

  Future<List<ParticipanteDTO>>? _futureParticipantes;
  
  Future<List<dynamic>>? _futureVotaciones;
  bool _mostrarFormularioNuevaVotacion = false;
  final TextEditingController _nuevaVotacionController = TextEditingController();
  bool _nuevaEsPopular = true;
  bool _nuevaEsExperta = false;
  String _nuevaMecanica = 'ESTANDAR';
  final TextEditingController _nuevosPuntosController = TextEditingController();
  List<CriterioFilaData> _nuevosCriteriosMulti = [];
  List<CriterioDTO> _criteriosPredefinidos = [];
  bool _cargandoCriterios = false;

  String? _estadoEvento;
  bool get _esFinalizado => _estadoEvento == 'FINALIZADO' || _estadoEvento == 'TERMINADO';
  bool get _esActivo => _estadoEvento == 'ACTIVO';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this); 
    _cargarDatosEvento();
    _cargarVotaciones(); 
    _cargarParticipantes();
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
        _estadoEvento = evento.estado ?? 'CREADO';
      });
    } catch (e) {
      print('Error cargando evento: $e');
    }
  }

  void _cargarVotaciones() {
    setState(() {
      _futureVotaciones = _votacionService.obtenerVotacionesPorEvento(widget.idEvento);
    });
  }

  void _cargarParticipantes() {
    setState(() {
      _futureParticipantes = _eventoService.obtenerParticipantes(widget.idEvento);
    });
  }

  Future<void> _seleccionarFecha(BuildContext context, bool esInicio) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: (esInicio ? _fechaInicio : _fechaFin) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    
    if (pickedDate != null && mounted) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime((esInicio ? _fechaInicio : _fechaFin) ?? DateTime.now()),
        builder: (BuildContext context, Widget? child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          );
        },
      );
      
      if (pickedTime != null) {
        final dateTimeCompleto = DateTime(
          pickedDate.year, pickedDate.month, pickedDate.day,
          pickedTime.hour, pickedTime.minute,
        );

        // Validar ANTES de actualizar la interfaz
        DateTime? nuevaInicio = esInicio ? dateTimeCompleto : _fechaInicio;
        DateTime? nuevaFin = esInicio ? _fechaFin : dateTimeCompleto;
        
        if (nuevaInicio != null && nuevaFin != null && nuevaInicio.isAfter(nuevaFin)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La fecha de inicio no puede ser posterior a la fecha de fin'), backgroundColor: Colors.red));
          return; // Salimos de la función sin actualizar el texto del botón ni intentar guardar
        }

        

        setState(() {
          if (esInicio) _fechaInicio = dateTimeCompleto; else _fechaFin = dateTimeCompleto;
        });
      _guardarCambiosGeneral();
      }
    }
  }

  Future<void> _seleccionarFechaVotacion(BuildContext context, bool esInicio) async {
    DateTime firstDate = _fechaInicio ?? DateTime(2000);
    DateTime lastDate = _fechaFin ?? DateTime(2101);
    DateTime initDate = (esInicio ? _fechaInicioVotacion : _fechaFinVotacion) ?? DateTime.now();

    if (initDate.isBefore(firstDate)) initDate = firstDate;
    if (initDate.isAfter(lastDate)) initDate = lastDate;

    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: initDate,
      firstDate: firstDate,
      lastDate: lastDate,
      locale: const Locale('es', 'ES'),
    );
    
    if (pickedDate != null && mounted) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(initDate),
        builder: (BuildContext context, Widget? child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          );
        },
      );
      
      if (pickedTime != null) {
        final dateTimeCompleto = DateTime(
          pickedDate.year, pickedDate.month, pickedDate.day,
          pickedTime.hour, pickedTime.minute,
        );

        // Validar ANTES de actualizar la interfaz
        DateTime? nuevaInicio = esInicio ? dateTimeCompleto : _fechaInicioVotacion;
        DateTime? nuevaFin = esInicio ? _fechaFinVotacion : dateTimeCompleto;

        
        if (nuevaInicio != null && nuevaFin != null && nuevaInicio.isAfter(nuevaFin)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La fecha de inicio no puede ser posterior a la fecha de fin'), backgroundColor: Colors.red));
          return; // Salimos de la función sin actualizar el texto del botón ni intentar guardar
        }

        if (nuevaInicio != null && _fechaInicio != null && nuevaInicio.isBefore( _fechaInicio!)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La fecha de inicio de la votación no puede ser anterior a la del evento'), backgroundColor: Colors.red));
          return; // Salimos de la función sin actualizar el texto del botón ni intentar guardar
        }

        if (nuevaFin != null && _fechaFin != null && nuevaFin.isAfter( _fechaFin!)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La fecha de fin de la votación no puede ser posterior a la del evento'), backgroundColor: Colors.red));
          return; // Salimos de la función sin actualizar el texto del botón ni intentar guardar
        }

        setState(() {
          if (esInicio) _fechaInicioVotacion = dateTimeCompleto; else _fechaFinVotacion = dateTimeCompleto;         
        });
      }
    }
  }

  Future<void> _editarFechaVotacion(BuildContext context, bool esInicio, dynamic votacion) async {
    DateTime firstDate = _fechaInicio ?? DateTime(2000);
    DateTime lastDate = _fechaFin ?? DateTime(2101);
    
    DateTime? fechaInicioVotacion = votacion['inicio'] != null ? DateTime.tryParse(votacion['inicio'].toString()) : null;
    DateTime? fechaFinVotacion = votacion['fin'] != null ? DateTime.tryParse(votacion['fin'].toString()) : null;
    DateTime initDate = (esInicio ? fechaInicioVotacion : fechaFinVotacion) ?? DateTime.now();

    if (initDate.isBefore(firstDate)) initDate = firstDate;
    if (initDate.isAfter(lastDate)) initDate = lastDate;

    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: initDate,
      firstDate: firstDate,
      lastDate: lastDate,
      locale: const Locale('es', 'ES'),
    );

    
    if (pickedDate != null && mounted) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(initDate),
        builder: (BuildContext context, Widget? child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          );
        },
      );
      
      if (pickedTime != null) {
        final dateTimeCompleto = DateTime(
          pickedDate.year, pickedDate.month, pickedDate.day,
          pickedTime.hour, pickedTime.minute,
        );

        // Validar ANTES de actualizar la interfaz
        DateTime? nuevaInicio = esInicio ? dateTimeCompleto : fechaInicioVotacion;
        DateTime? nuevaFin = esInicio ? fechaFinVotacion : dateTimeCompleto;
        

        // Validaciones específicas para fechas de votación
        if (nuevaInicio != null && nuevaFin != null && nuevaInicio.isAfter(nuevaFin)) {
          if (esInicio) {
            nuevaFin = nuevaInicio.add(const Duration(hours: 1));
          } else {
            nuevaInicio = nuevaFin.subtract(const Duration(hours: 1));
          }
        }

        if (nuevaInicio != null && _fechaInicio != null && nuevaInicio.isBefore( _fechaInicio!)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La fecha de inicio de la votación no puede ser anterior a la del evento'), backgroundColor: Colors.red));
          return; // Salimos de la función sin actualizar el texto del botón ni intentar guardar
        }

        if (nuevaFin != null && _fechaFin != null && nuevaFin.isAfter( _fechaFin!)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La fecha de fin de la votación no puede ser posterior a la del evento'), backgroundColor: Colors.red));
          return; // Salimos de la función sin actualizar el texto del botón ni intentar guardar
        }

       
      
      setState(() {
        votacion['inicio'] = nuevaInicio?.toIso8601String();
        votacion['fin'] = nuevaFin?.toIso8601String();
      });
      
      await _guardarCambiosVotacion(votacion);
      _cargarVotaciones();
      }
    }
  }

  void _onTextoCambiado(String _) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    // Retrasa la ejecución para guardar autom谩ticamente tras modificar el texto.
    _debounce = Timer(const Duration(milliseconds: 1000), () {
      _guardarCambiosGeneral();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nombreController.dispose();
    _descripcionController.dispose();
    _nuevaVotacionController.dispose();
    _nuevosPuntosController.dispose();
    for (var f in _nuevosCriteriosMulti) {
      f.dispose();
    }
    _debounce?.cancel();
    super.dispose();
  }

void cargarFechasVotacionNueva(){
  _fechaInicioVotacion = _fechaInicioVotacion ?? _fechaInicio;
  _fechaFinVotacion = _fechaFinVotacion ?? _fechaFin;
}

  Future<void> _cargarCriteriosPredefinados() async {
    if (_criteriosPredefinidos.isNotEmpty || _cargandoCriterios) return;
    setState(() => _cargandoCriterios = true);
    try {
      final criterios = await _criterioService.obtenerCriteriosPredefinidos();
      if (mounted) setState(() {
        _criteriosPredefinidos = criterios;
        _cargandoCriterios = false;
      });
    } catch (_) {
      if (mounted) setState(() => _cargandoCriterios = false);
    }
  }

  double _totalPesoNuevo() {
    return _nuevosCriteriosMulti.fold(
        0.0, (sum, f) => sum + (double.tryParse(f.pesoController.text) ?? 0.0));
  }

  Widget _buildPanelMulticriterioNuevo() {
    final totalPeso = _totalPesoNuevo();
    final pesoValido = (totalPeso - 100.0).abs() < 0.01;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Criterios', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            TextButton.icon(
              onPressed: _cargandoCriterios
                  ? null
                  : () => setState(() => _nuevosCriteriosMulti.add(CriterioFilaData())),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('+ Criterio', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
        ...List.generate(_nuevosCriteriosMulti.length, (i) {
          final fila = _nuevosCriteriosMulti[i];
          final List<DropdownMenuItem<String>> items = [
            ..._criteriosPredefinidos.map((c) => DropdownMenuItem<String>(
                  value: c.id.toString(),
                  child: Text(c.nombre, style: const TextStyle(fontSize: 12)),
                )),
            const DropdownMenuItem<String>(
              value: '__nuevo__',
              child: Text('+ Crear nuevo criterio',
                  style: TextStyle(fontSize: 12, color: Colors.blue)),
            ),
          ];
          final String? dropdownValue = fila.esPersonalizado
              ? '__nuevo__'
              : (fila.idCriterio != null ? fila.idCriterio.toString() : null);

          return Card(
            margin: const EdgeInsets.only(bottom: 6),
            color: Colors.grey.shade50,
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<String>(
                          value: dropdownValue,
                          hint: const Text('Criterio', style: TextStyle(fontSize: 12)),
                          decoration: const InputDecoration(
                              border: OutlineInputBorder(), isDense: true),
                          items: items,
                          onChanged: (val) => setState(() {
                            if (val == '__nuevo__') {
                              fila.esPersonalizado = true;
                              fila.idCriterio = null;
                            } else {
                              fila.esPersonalizado = false;
                              fila.idCriterio = int.tryParse(val ?? '');
                            }
                          }),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 70,
                        child: TextField(
                          controller: fila.pesoController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Peso %',
                              border: OutlineInputBorder(),
                              isDense: true),
                          style: const TextStyle(fontSize: 12),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline,
                            color: Colors.red, size: 18),
                        onPressed: () => setState(() {
                          fila.dispose();
                          _nuevosCriteriosMulti.removeAt(i);
                        }),
                      ),
                    ],
                  ),
                  if (fila.esPersonalizado) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: fila.nombreController,
                            decoration: const InputDecoration(
                                labelText: 'Nombre del criterio',
                                border: OutlineInputBorder(),
                                isDense: true),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 55,
                          child: TextField(
                            controller: fila.valorMinController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Mín',
                                border: OutlineInputBorder(),
                                isDense: true),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 55,
                          child: TextField(
                            controller: fila.valorMaxController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'M谩x',
                                border: OutlineInputBorder(),
                                isDense: true),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        }),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: pesoValido ? Colors.green.shade50 : Colors.red.shade50,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
                color: pesoValido ? Colors.green.shade200 : Colors.red.shade200),
          ),
          child: Row(
            children: [
              Icon(pesoValido ? Icons.check_circle_outline : Icons.error_outline,
                  size: 15, color: pesoValido ? Colors.green.shade700 : Colors.red),
              const SizedBox(width: 5),
              Text(
                'Total: ${totalPeso.toStringAsFixed(0)}% / 100%'
                '${pesoValido ? '' : '  (debe ser 100%)'}',
                style: TextStyle(
                    fontSize: 11,
                    color: pesoValido ? Colors.green.shade700 : Colors.red),
              ),
            ],
          ),
        ),
      ],
    );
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
          Tab(text: 'Votaciones'),
          Tab(text: 'Reglas'),
          Tab(text: 'Usuarios'),
        ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTabGeneral(),
          _buildTabVotaciones(), 
          _buildTabReglas(),
          _buildTabUsuarios(),
        ],
      ),
    );
  }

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
                  TextField(controller: _nombreController, enabled: !_esFinalizado, onChanged: _onTextoCambiado, decoration: const InputDecoration(labelText: 'Nombre del Evento', border: OutlineInputBorder())),
                  const SizedBox(height: 20),
                  TextField(controller: _descripcionController, enabled: !_esFinalizado, onChanged: _onTextoCambiado, maxLines: 4, decoration: const InputDecoration(labelText: 'Descripción del Evento', border: OutlineInputBorder())),
                  const SizedBox(height: 20),
                  const Text("Fechas de Votación", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: (_esFinalizado || _esActivo) ? null : () => _seleccionarFecha(context, true), 
                          icon: const Icon(Icons.calendar_today, size: 16), 
                          label: Text(_fechaInicio == null 
                            ? 'Inicio' 
                            : '${_fechaInicio!.day.toString().padLeft(2, '0')}/${_fechaInicio!.month.toString().padLeft(2, '0')}/${_fechaInicio!.year} ${_fechaInicio!.hour.toString().padLeft(2, '0')}:${_fechaInicio!.minute.toString().padLeft(2, '0')}'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _esFinalizado ? null : () => _seleccionarFecha(context, false), 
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

  Widget _buildTabVotaciones() {
    cargarFechasVotacionNueva();
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Votaciones del Evento', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              if (!_esFinalizado)
                ElevatedButton.icon(
                  onPressed: () => setState(() => _mostrarFormularioNuevaVotacion = !_mostrarFormularioNuevaVotacion),
                  icon: Icon(_mostrarFormularioNuevaVotacion ? Icons.close : Icons.add),
                  label: Text(_mostrarFormularioNuevaVotacion ? 'Cancelar' : 'Añadir Votación'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _mostrarFormularioNuevaVotacion ? Colors.grey.shade200 : Colors.blue,
                    foregroundColor: _mostrarFormularioNuevaVotacion ? Colors.black87 : Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 300),
            crossFadeState: _mostrarFormularioNuevaVotacion ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: Card(
              elevation: 2,
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Añadir nueva categoría', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _nuevaVotacionController,
                            decoration: const InputDecoration(
                              hintText: 'Nombre (ej. Mejor Diseño)',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _nuevaMecanica,
                            decoration: const InputDecoration(labelText: 'Mecánica', border: OutlineInputBorder(), isDense: true),
                            items: const [
                              DropdownMenuItem(value: 'ESTANDAR', child: Text('Estándar (1-10)', style: TextStyle(fontSize: 13))),
                              DropdownMenuItem(value: 'REPARTO', child: Text('Reparto de Puntos', style: TextStyle(fontSize: 13))),
                              DropdownMenuItem(value: 'RANKING', child: Text('Ranking (Top 3)', style: TextStyle(fontSize: 13))),
                              DropdownMenuItem(value: 'MULTICRITERIO', child: Text('Multicriterio', style: TextStyle(fontSize: 13))),
                            ],
                            onChanged: (val) {
                              setState(() => _nuevaMecanica = val!);
                              if (val == 'MULTICRITERIO') _cargarCriteriosPredefinados();
                            },
                          ),
                        ),
                        if (_nuevaMecanica == 'REPARTO') ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _nuevosPuntosController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'Puntos Max', border: OutlineInputBorder(), isDense: true),
                            ),
                          ),
                        ]
                      ],
                    ),
                    if (_nuevaMecanica == 'MULTICRITERIO')
                      _buildPanelMulticriterioNuevo(),
                                  
                    const SizedBox(height: 10),
                    const Text("Fechas de votación", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: (_esFinalizado) ? null : () => _seleccionarFechaVotacion(context, true), 
                            icon: const Icon(Icons.calendar_today, size: 16), 
                            label: Text(_fechaInicioVotacion == null 
                              ? 'Inicio' 
                              : '${_fechaInicioVotacion!.day.toString().padLeft(2, '0')}/${_fechaInicioVotacion!.month.toString().padLeft(2, '0')}/${_fechaInicioVotacion!.year} ${_fechaInicioVotacion!.hour.toString().padLeft(2, '0')}:${_fechaInicioVotacion!.minute.toString().padLeft(2, '0')}'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _esFinalizado ? null : () => _seleccionarFechaVotacion(context, false), 
                            icon: const Icon(Icons.calendar_today, size: 16), 
                            label: Text(_fechaFinVotacion == null 
                              ? 'Fin' 
                              : '${_fechaFinVotacion!.day.toString().padLeft(2, '0')}/${_fechaFinVotacion!.month.toString().padLeft(2, '0')}/${_fechaFinVotacion!.year} ${_fechaFinVotacion!.hour.toString().padLeft(2, '0')}:${_fechaFinVotacion!.minute.toString().padLeft(2, '0')}'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: CheckboxListTile(
                            title: const Text('Popular', style: TextStyle(fontSize: 13)),
                            value: _nuevaEsPopular,
                            dense: true,
                            controlAffinity: ListTileControlAffinity.leading,
                            onChanged: (val) => setState(() => _nuevaEsPopular = val!),
                          ),
                        ),
                        Expanded(
                          child: CheckboxListTile(
                            title: const Text('Experta (Jurado)', style: TextStyle(fontSize: 13)),
                            value: _nuevaEsExperta,
                            dense: true,
                            controlAffinity: ListTileControlAffinity.leading,
                            onChanged: (val) => setState(() => _nuevaEsExperta = val!),
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: () async {
                            if (_nuevaVotacionController.text.isNotEmpty) {
                              try {
                                int? puntos = _nuevaMecanica == 'REPARTO' ? int.tryParse(_nuevosPuntosController.text) : null;

                                if (_nuevaMecanica == 'REPARTO' && (puntos == null || puntos <= 0)) {
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Debe indicar los puntos a repartir (ej. 100)')));
                                  return;
                                }

                                // Validación de pesos para MULTICRITERIO
                                if (_nuevaMecanica == 'MULTICRITERIO') {
                                  if (_nuevosCriteriosMulti.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Añade al menos un criterio para la Votación Multicriterio')));
                                    return;
                                  }
                                  final total = _totalPesoNuevo();
                                  if ((total - 100.0).abs() > 0.01) {
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Los pesos deben sumar 100% (actual: ${total.toStringAsFixed(0)}%)')));
                                    return;
                                  }
                                }

                                final idVotacion = await _votacionService.crearVotacion(
                                  widget.idEvento,
                                  _nuevaVotacionController.text,
                                  _fechaInicioVotacion ?? DateTime.now(),
                                  _fechaFinVotacion ?? DateTime.now(),
                                  _nuevaEsPopular,
                                  _nuevaEsExperta,
                                  _nuevaMecanica,
                                  puntos,
                                );

                                // Enlaza los criterios si la Mecánica es MULTICRITERIO
                                if (_nuevaMecanica == 'MULTICRITERIO' && _nuevosCriteriosMulti.isNotEmpty) {
                                  final criterios = _nuevosCriteriosMulti.map((f) {
                                    final peso = double.tryParse(f.pesoController.text) ?? 0;
                                    if (f.esPersonalizado) {
                                      return {
                                        'nombre': f.nombreController.text.trim(),
                                        'valorMin': double.tryParse(f.valorMinController.text) ?? 0,
                                        'valorMax': double.tryParse(f.valorMaxController.text) ?? 10,
                                        'peso': peso,
                                      };
                                    } else {
                                      return {'idCriterio': f.idCriterio, 'peso': peso};
                                    }
                                  }).toList();
                                  await _votacionService.asignarCriterios(idVotacion, criterios);
                                }

                                _nuevaVotacionController.clear();
                                setState(() {
                                  _nuevaEsPopular = true;
                                  _nuevaEsExperta = false;
                                  _nuevaMecanica = 'ESTANDAR';
                                  _nuevosPuntosController.clear();
                                  for (var f in _nuevosCriteriosMulti) { f.dispose(); }
                                  _nuevosCriteriosMulti = [];
                                  _mostrarFormularioNuevaVotacion = false;
                                });
                                _cargarVotaciones();
                              } catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                              }
                            }
                          },
                          icon: const Icon(Icons.add),
                          label: const Text('Añadir'),
                        )
                      ],
                    )
                  ],
                ),
              ),
            ),
          ),
          
          if (_mostrarFormularioNuevaVotacion) const SizedBox(height: 20),
          if (_mostrarFormularioNuevaVotacion) const Divider(),
          if (_mostrarFormularioNuevaVotacion) const SizedBox(height: 10),
          
          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: _futureVotaciones,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
                
                final votaciones = snapshot.data ?? [];
                if (votaciones.isEmpty) return const Center(child: Text('No hay votaciones registradas.'));

                return GridView.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 300,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: 1.15,
                  ),
                  itemCount: votaciones.length,
                  itemBuilder: (context, index) {
                    return _buildVotacionCard(votaciones[index]);
                  },
                );
              },
            ),
          )
        ],
      ),
    );
  }

  Widget _buildVotacionCard(dynamic votacion) {
    final nombre = votacion['nombre'] ?? votacion['tipo'] ?? 'Sin nombre';
    final mecanica = votacion['tipoMecanica'] ?? votacion['tipo_mecanica'] ?? 'ESTANDAR';
    final esPopular = votacion['votacionPopular'] == true;
    final esExperta = votacion['votacionExperta'] == true;
    final estado = votacion['estado'] ?? 'CREADA';

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => _mostrarOpcionesVotacion(context, votacion),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          nombre,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Icon(Icons.more_vert, size: 18, color: Colors.grey),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    mecanica,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 4.0,
                    runSpacing: 4.0,
                    children: [
                      if (esPopular)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.blue.shade200)),
                          child: const Text('Popular', style: TextStyle(fontSize: 10, color: Colors.blue, fontWeight: FontWeight.bold)),
                        ),
                      if (esExperta)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: Colors.purple.shade50, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.purple.shade200)),
                          child: const Text('Experta', style: TextStyle(fontSize: 10, color: Colors.purple, fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildBadgeEstado(estado),
                ],
              ),
              Center(
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _mostrarDialogoPremios(context, votacion),
                    icon: const Icon(Icons.emoji_events, color: Colors.orange, size: 16),
                    label: const Text('Premios', style: TextStyle(color: Colors.orange, fontSize: 12, fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.orange),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _mostrarOpcionesVotacion(BuildContext context, dynamic votacion) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        final TextEditingController nombreCtrl = TextEditingController(text: votacion['nombre'] ?? votacion['tipo'] ?? '');
        bool esPopular = votacion['votacionPopular'] == true;
        bool esExperta = votacion['votacionExperta'] == true;

        return StatefulBuilder(
          builder: (modalContext, setStateSheet) {
            final inicioD = votacion['inicio'] != null ? DateTime.tryParse(votacion['inicio'].toString()) : null;
            final finD = votacion['fin'] != null ? DateTime.tryParse(votacion['fin'].toString()) : null;
            final String estadoVotacion = votacion['estado'] ?? 'CREADA';
            final bool isFinalizada = estadoVotacion == 'FINALIZADA' || estadoVotacion == 'TERMINADA';
            final bool isActivaOPausada = estadoVotacion == 'ACTIVA' || estadoVotacion == 'PAUSADA';
            final bool isCreada = estadoVotacion == 'CREADA' || estadoVotacion == 'PROGRAMADA';

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
                top: 24, left: 24, right: 24
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Configuración de la Votación',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 20),
                    if (!_esFinalizado && isCreada) ...[
                      Focus(
                        onFocusChange: (hasFocus) async {
                          if (!hasFocus) {
                            if (votacion['nombre'] != nombreCtrl.text.trim()) {
                              votacion['nombre'] = nombreCtrl.text.trim();
                              await _guardarCambiosVotacion(votacion);
                              _cargarVotaciones();
                            }
                          }
                        },
                        child: TextField(
                          controller: nombreCtrl,
                          decoration: const InputDecoration(labelText: 'Nombre', border: OutlineInputBorder(), isDense: true),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: CheckboxListTile(
                              title: const Text('Popular', style: TextStyle(fontSize: 13)),
                              value: esPopular,
                              dense: true,
                              controlAffinity: ListTileControlAffinity.leading,
                              contentPadding: EdgeInsets.zero,
                              onChanged: (val) async {
                                setStateSheet(() => esPopular = val!);
                                votacion['votacionPopular'] = esPopular;
                                await _guardarCambiosVotacion(votacion);
                                _cargarVotaciones();
                              },
                            ),
                          ),
                          Expanded(
                            child: CheckboxListTile(
                              title: const Text('Experta (Jurado)', style: TextStyle(fontSize: 13)),
                              value: esExperta,
                              dense: true,
                              controlAffinity: ListTileControlAffinity.leading,
                              contentPadding: EdgeInsets.zero,
                              onChanged: (val) async {
                                setStateSheet(() => esExperta = val!);
                                votacion['votacionExperta'] = esExperta;
                                await _guardarCambiosVotacion(votacion);
                                _cargarVotaciones();
                              },
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 30),
                    ] else ...[
                      Text(
                        votacion['nombre'] ?? votacion['tipo'] ?? 'Sin nombre',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 20),
                    ],

                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.play_arrow, color: Colors.green),
                      title: const Text('Modificar fecha de inicio'),
                      subtitle: Text(inicioD == null 
                        ? 'Sin definir' 
                        : '${inicioD.day.toString().padLeft(2, '0')}/${inicioD.month.toString().padLeft(2, '0')}/${inicioD.year} ${inicioD.hour.toString().padLeft(2, '0')}:${inicioD.minute.toString().padLeft(2, '0')}'),
                      enabled: !_esFinalizado && isCreada,
                      onTap: () async {
                        Navigator.pop(ctx);
                        await _editarFechaVotacion(context, true, votacion);
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.stop, color: Colors.red),
                      title: const Text('Modificar fecha de fin'),
                      subtitle: Text(finD == null 
                        ? 'Sin definir' 
                        : '${finD.day.toString().padLeft(2, '0')}/${finD.month.toString().padLeft(2, '0')}/${finD.year} ${finD.hour.toString().padLeft(2, '0')}:${finD.minute.toString().padLeft(2, '0')}'),
                      enabled: !_esFinalizado && (isCreada || isActivaOPausada),
                      onTap: () async {
                        Navigator.pop(ctx);
                        await _editarFechaVotacion(context, false, votacion);
                      },
                    ),
                    if (!_esFinalizado && isCreada) ...[
                      const Divider(),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.delete, color: Colors.red),
                        title: const Text('Eliminar votación', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                        onTap: () {
                          Navigator.pop(ctx);
                          _confirmarEliminacionVotacion(context, votacion['id']);
                        },
                      ),
                    ],
                    if (estadoVotacion == 'ACTIVA') ...[
                      const Divider(),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.pause, color: Colors.orange),
                        title: const Text('Pausar votación', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                        onTap: () async {
                          Navigator.pop(ctx);
                          try {
                            await _votacionService.pausarVotacion(votacion['id']);
                            _cargarVotaciones();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Votación pausada')));
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al pausar: $e')));
                            }
                          }
                        },
                      ),
                    ],
                    if (estadoVotacion == 'PAUSADA') ...[
                      const Divider(),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.play_arrow, color: Colors.green),
                        title: const Text('Reanudar votación', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                        onTap: () async {
                          Navigator.pop(ctx);
                          try {
                            await _votacionService.reanudarVotacion(votacion['id']);
                            _cargarVotaciones();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Votación reanudada')));
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al reanudar: $e')));
                            }
                          }
                        },
                      ),
                    ],
                    if (isActivaOPausada) ...[
                      const Divider(),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.stop_circle, color: Colors.red),
                        title: const Text('Finalizar votación', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                        onTap: () {
                          Navigator.pop(ctx);
                          _confirmarFinalizacionVotacion(context, votacion);
                        },
                      ),
                    ],
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          }
        );
      },
    );
  }

Widget _buildBadgeEstado(String? estado) {
    Color bgColor;
    Color textColor;

    switch (estado) {
      case 'ACTIVA':
        bgColor = Colors.green.withOpacity(0.2);
        textColor = Colors.green;
        break;
      case 'PAUSADA':
        bgColor = Colors.orange.withOpacity(0.2);
        textColor = Colors.orange;
        break;
      case 'PROGRAMADA':
      case 'CREADA':
        bgColor = Colors.blue.withOpacity(0.2);
        textColor = Colors.blue;
        break;
      case 'FINALIZADA':
      case 'TERMINADA':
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
      child: Text(estado ?? 'CREADA', 
        style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildTabReglas() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        SwitchListTile(title: const Text('Permitir autoVotación'), subtitle: const Text('Los participantes pueden votar por su propio proyecto.'), value: _permitirAutovoto, onChanged: _esFinalizado ? null : (val) { setState(() => _permitirAutovoto = val); _guardarReglas(); }),
        SwitchListTile(title: const Text('Votación anónima'), subtitle: const Text('Oculta el nombre de los votantes.'), value: _votacionAnonima, onChanged: _esFinalizado ? null : (val) { setState(() => _votacionAnonima = val); _guardarReglas(); }),
        SwitchListTile(title: const Text('Comentarios obligatorios'), value: _comentariosObligatorios, onChanged: _esFinalizado ? null : (val) { setState(() => _comentariosObligatorios = val); _guardarReglas(); }),
      ],
    );
  }

  Widget _buildTabUsuarios() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Participantes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              if (!_esFinalizado)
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
                            setState(() { _futureParticipantes = _eventoService.obtenerParticipantes(widget.idEvento); });
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('Recargar'),
                        ),
                      ],
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

                if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));

                final participantes = snapshot.data ?? [];
                if (participantes.isEmpty) return const Center(child: Text('No hay participantes asignados'));

                return Container(
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.black12)),
                  child: SingleChildScrollView(
                    child: DataTable(
                      columns: const [DataColumn(label: Text('Nombre')), DataColumn(label: Text('Email')), DataColumn(label: Text('Rol')), DataColumn(label: Text('Eliminar'))],
                      rows: participantes.map((p) => DataRow(cells: [
                        DataCell(Text(p.nombreUsuario)),
                        DataCell(Text(p.emailUsuario)),
                        DataCell(
                          DropdownButton<String>(
                            underline: const SizedBox(), // Quita la línea inferior para un Diseño más limpio en la tabla
                            value: ['ORGANIZADOR', 'JURADO', 'PARTICIPANTE', 'PUBLICO'].contains(p.rol) ? p.rol : 'PUBLICO',
                            items: const [
                              DropdownMenuItem(value: 'ORGANIZADOR', child: Text('Organizador')),
                              DropdownMenuItem(value: 'JURADO', child: Text('Jurado')),
                              DropdownMenuItem(value: 'PARTICIPANTE', child: Text('Participante')),
                              DropdownMenuItem(value: 'PUBLICO', child: Text('Público')),
                            ],
                            onChanged: _esFinalizado ? null : (String? nuevoRol) async {
                              if (nuevoRol != null && nuevoRol != p.rol) {
                                try {
                                  await _eventoService.actualizarRolParticipante(p.id, nuevoRol);
                                  if (mounted) {
                                    setState(() { _futureParticipantes = _eventoService.obtenerParticipantes(widget.idEvento); });
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Rol actualizado con Exito')));
                                  }
                                } catch (e) {
                                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
                                }
                              }
                            },
                          ),
                        ),
                        DataCell(IconButton(icon: Icon(Icons.delete, color: _esFinalizado ? Colors.grey : Colors.red), onPressed: _esFinalizado ? null : () => _confirmarEliminacionParticipante(context, p.id, p.nombreUsuario))),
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

  void _guardarReglas() {
    print("Guardando reglas autom谩ticamente...");
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reglas actualizadas'), duration: Duration(seconds: 1)));
  }

  Future<void> _guardarCambiosGeneral() async {
    if (_esFinalizado) return;

    if (_fechaInicio != null && _fechaFin != null && _fechaInicio!.isAfter(_fechaFin!)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La fecha de inicio no puede ser posterior a la fecha de fin'), backgroundColor: Colors.red));
      }
      return;
    }

    try {
      await _eventoService.editarEvento(widget.idEvento, _nombreController.text, _descripcionController.text, null, _fechaInicio, _fechaFin);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Guardado automáticamente'), duration: Duration(seconds: 1)));
    } catch (e) {
      print('Error al guardar: $e');
    }
  }

  Future<void> _guardarCambiosVotacion(dynamic votacion) async {
    if (_esFinalizado) return;

    try {
      DateTime? fechaInicioVotacion = votacion['inicio'] != null ? DateTime.tryParse(votacion['inicio'].toString()) : null;
      DateTime? fechaFinVotacion = votacion['fin'] != null ? DateTime.tryParse(votacion['fin'].toString()) : null;

      if (fechaInicioVotacion != null && fechaFinVotacion != null && fechaInicioVotacion.isAfter(fechaFinVotacion)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La fecha de inicio no puede ser posterior a la fecha de fin'), backgroundColor: Colors.red));
        }
        return;
      }

      final bool esPopular = votacion['votacionPopular'] == true || votacion['votacion_popular'] == true;
      final bool esExperta = votacion['votacionExperta'] == true || votacion['votacion_experta'] == true;
      final String mecanica = votacion['tipoMecanica'] ?? votacion['tipo_mecanica'] ?? 'ESTANDAR';
      final int idVotacion = votacion['id'] is int ? votacion['id'] : int.parse(votacion['id'].toString());
      final int? puntos = votacion['puntosMaximos'] != null ? int.tryParse(votacion['puntosMaximos'].toString()) : null;

      await _votacionService.editarVotacion(
        idVotacion, 
        widget.idEvento, 
        votacion['nombre'] ?? votacion['tipo'] ?? 'Sin nombre', 
        fechaInicioVotacion, 
        fechaFinVotacion, 
        esPopular, 
        esExperta, 
        mecanica, 
        puntos
      );
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Guardado automáticamente'), duration: Duration(seconds: 1)));
    } catch (e) {
      print('Error al guardar votación: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al guardar: $e'), backgroundColor: Colors.red));
      }
    }
  }


  void _mostrarDialogoPremios(BuildContext context, dynamic votacion) {
  final int idVotacion = votacion['id'];
  final String nombreVotacion = votacion['nombre'] ?? votacion['tipo'] ?? 'Sin nombre';

  List<Map<String, dynamic>> premios = [];
  bool cargando = true;

  final nombreCtrl  = TextEditingController();
  final ordenCtrl   = TextEditingController();
  final cuantiaCtrl = TextEditingController();
  final formKey = GlobalKey<FormState>();

  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setStateDialog) {
        if (cargando) {
          _categoriaService.obtenerPremiosPorVotacion(idVotacion).then((data) {
            setStateDialog(() {
              premios  = data;
              cargando = false;
              ordenCtrl.text = (premios.length + 1).toString();
            });
          }).catchError((_) {
            setStateDialog(() => cargando = false);
          });
        }

        return AlertDialog(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Premios', style: TextStyle(fontWeight: FontWeight.bold)),
              Text(nombreVotacion, style: const TextStyle(fontSize: 13, color: Colors.grey)),
            ],
          ),
          content: SizedBox(
            width: 480,
            child: cargando
                ? const Center(child: CircularProgressIndicator())
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (premios.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text('No hay premios todavía.',
                              style: TextStyle(color: Colors.grey.shade500)),
                        )
                      else
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 200),
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: premios.length,
                            itemBuilder: (_, i) {
                              final p = premios[i];
                              return ListTile(
                                dense: true,
                                leading: CircleAvatar(
                                  radius: 14,
                                  backgroundColor: Colors.orange.shade100,
                                  child: Text('${p['orden']}',
                                      style: const TextStyle(fontSize: 11, color: Colors.orange)),
                                ),
                                title: Text(p['nombre'] ?? ''),
                                subtitle: (p['cuantia'] ?? '').isNotEmpty ? Text(p['cuantia']) : null,
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
                                  onPressed: () async {
                                    try {
                                      await _categoriaService.eliminarPremio(p['id'] as int);
                                      final actualizados = await _categoriaService.obtenerPremiosPorVotacion(idVotacion);
                                      setStateDialog(() {
                                        premios = actualizados;
                                        ordenCtrl.text = (premios.length + 1).toString();
                                      });
                                    } catch (e) {
                                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
                                    }
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                      const Divider(),
                      const SizedBox(height: 8),
                      Form(
                        key: formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Añadir premio',
                                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: nombreCtrl,
                              decoration: _inputDec('Nombre del premio *'),
                              validator: (v) => (v == null || v.trim().isEmpty) ? 'Obligatorio' : null,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: TextFormField(
                                    controller: ordenCtrl,
                                    decoration: _inputDec('Orden *'),
                                    keyboardType: TextInputType.number,
                                    validator: (v) {
                                      if (v == null || v.trim().isEmpty) return 'Obligatorio';
                                      if (int.tryParse(v) == null || int.parse(v) < 1) return 'Número positivo';
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 3,
                                  child: TextFormField(
                                    controller: cuantiaCtrl,
                                    decoration: _inputDec('Cuantía / Trofeo (opcional)'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cerrar'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              onPressed: cargando ? null : () async {
                if (!formKey.currentState!.validate()) return;
                try {
                  await _categoriaService.crearPremioParaVotacion(
                    idVotacion: idVotacion,
                    nombre: nombreCtrl.text.trim(),
                    orden: int.parse(ordenCtrl.text.trim()),
                    cuantia: cuantiaCtrl.text.trim(),
                  );
                  final actualizados = await _categoriaService.obtenerPremiosPorVotacion(idVotacion);
                  setStateDialog(() {
                    premios = actualizados;
                    nombreCtrl.clear();
                    cuantiaCtrl.clear();
                    ordenCtrl.text = (premios.length + 1).toString();
                  });
                } catch (e) {
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
                }
              },
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Añadir', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    ),
  );
}

InputDecoration _inputDec(String label) {
  return InputDecoration(
    labelText: label,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    isDense: true,
  );
}

  void _confirmarFinalizacionVotacion(BuildContext context, dynamic votacion) {
    if (votacion == null || votacion['id'] == null) return;
    final int idVotacion = votacion['id'] is int ? votacion['id'] : int.parse(votacion['id'].toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Finalizar Votación'),
        content: const Text('¿Estás seguro de que quieres finalizar la votación?\n\nEsta acción no se puede deshacer y no se permitirán más votos.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await _votacionService.finalizarVotacion(idVotacion);
                if (mounted) {
                  _cargarVotaciones();
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Votación finalizada')));
                }
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al finalizar: $e'), backgroundColor: Colors.red));
              }
            },
            child: const Text('Finalizar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _confirmarEliminacionVotacion(BuildContext context, dynamic idVotacionObj) {
    if (idVotacionObj == null) return;
    final int idVotacion = idVotacionObj is int ? idVotacionObj : int.parse(idVotacionObj.toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar Votación'),
        content: const Text('¿Seguro? Todos los votos asociados se eliminarán.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await _votacionService.eliminarVotacion(idVotacion);
                if (mounted) {
                  _cargarVotaciones(); 
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Votación eliminada')));
                }
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
              }
            },
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _mostrarModalAsignar(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(padding: MediaQuery.of(context).viewInsets, child: ModalAsignarUsuario(idEvento: widget.idEvento)),
    ).then((_) {
      setState(() { _futureParticipantes = _eventoService.obtenerParticipantes(widget.idEvento); });
    });
  }

  void _confirmarEliminacionParticipante(BuildContext context, int idParticipante, String nombre) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar participante?'),
        content: Text('¿Estás seguro de que quieres quitar a $nombre del evento?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await _eventoService.eliminarParticipante(idParticipante);
                if (mounted) {
                  setState(() { _futureParticipantes = _eventoService.obtenerParticipantes(widget.idEvento); });
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Participante eliminado')));
                }
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
              }
            },
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}









