import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/evento_service.dart';
import '../services/votacion_service.dart';
import '../services/criterio_service.dart';
import '../models/criterio_dto.dart';
import '../models/criterio_fila_data.dart';

// Almacena y controla el estado de cada categoría a crear.
class CategoriaItem {
  TextEditingController controller;
  bool popularHabilitada;
  bool expertaHabilitada;
  DateTime? fechaInicioVotacion;
  DateTime? fechaFinVotacion;
  String tipoMecanica;
  TextEditingController puntosController;
  List<CriterioFilaData> criteriosMulti;

  CategoriaItem({
    required this.controller,
    this.popularHabilitada = true,
    this.expertaHabilitada = false,
    this.fechaInicioVotacion,
    this.fechaFinVotacion,
    this.tipoMecanica = 'ESTANDAR',
    TextEditingController? puntosController,
    List<CriterioFilaData>? criteriosMulti,
  })  : puntosController = puntosController ?? TextEditingController(),
        criteriosMulti = criteriosMulti ?? [];
}

class ModalCrearEvento extends StatefulWidget {
  const ModalCrearEvento({super.key});

  @override
  State<ModalCrearEvento> createState() => _ModalCrearEventoState();
}

class _ModalCrearEventoState extends State<ModalCrearEvento> {
  final _eventoService = EventoService();
  final _votacionService = VotacionService();
  final _criterioService = CriterioService();

  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _descripcionController = TextEditingController();

  DateTime? _fechaInicio;
  DateTime? _fechaFin;
  DateTime? _fechaInicioVotacion;
  DateTime? _fechaFinVotacion;

  final List<CategoriaItem> _categorias = [];
  List<CriterioDTO> _criteriosPredefinidos = [];
  bool _cargandoCriterios = false;
  bool _guardando = false; // Nueva bandera para evitar doble envío

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    for (var cat in _categorias) {
      cat.controller.dispose();
      cat.puntosController.dispose();
      for (var f in cat.criteriosMulti) {
        f.dispose();
      }
    }
    super.dispose();
  }

  Future<void> _cargarCriteriosPredefinidos() async {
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

  Future<void> _seleccionarFecha(BuildContext context, bool esInicio) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: (esInicio ? _fechaInicio : _fechaFin) ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2050),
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

        DateTime? nuevaInicio = esInicio ? dateTimeCompleto : _fechaInicio;
        DateTime? nuevaFin = esInicio ? _fechaFin : dateTimeCompleto;

        if (nuevaInicio != null && nuevaFin != null && nuevaInicio.isAfter(nuevaFin)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('La fecha de inicio no puede ser posterior a la fecha de fin'),
              backgroundColor: Colors.red));
          return;
        }

        setState(() {
          if (esInicio) _fechaInicio = dateTimeCompleto; else _fechaFin = dateTimeCompleto;
        });
      }
    }
  }

  Future<void> _seleccionarFechaVotacion(BuildContext context, bool esInicio, CategoriaItem cat) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: (esInicio ? cat.fechaInicioVotacion : cat.fechaFinVotacion) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    
    if (pickedDate != null && mounted) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime((esInicio ? cat.fechaInicioVotacion ?? _fechaInicio : cat.fechaFinVotacion ?? _fechaFin) ?? DateTime.now()),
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
        DateTime? nuevaInicio = esInicio ? dateTimeCompleto : cat.fechaInicioVotacion;
        DateTime? nuevaFin = esInicio ? cat.fechaFinVotacion : dateTimeCompleto;

        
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
          if (esInicio) cat.fechaInicioVotacion = dateTimeCompleto; else cat.fechaFinVotacion = dateTimeCompleto;         
        });
      }
    }
  }


  void _addCategoriaField() {
    setState(() {
      _categorias.insert(0, CategoriaItem(controller: TextEditingController(),fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin));
    });
  }

  void _addCategoriaDesdePlantilla(String tipo) {
    List<CategoriaItem> plantilla = [];
    switch (tipo) {
      case 'ESTANDAR':
          plantilla = [
          CategoriaItem(controller: TextEditingController(text: 'Innovación'), tipoMecanica: 'ESTANDAR', popularHabilitada: true, expertaHabilitada: true, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin),
          CategoriaItem(controller: TextEditingController(text: 'Técnica'), tipoMecanica: 'ESTANDAR', popularHabilitada: false, expertaHabilitada: true, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin),
          CategoriaItem(controller: TextEditingController(text: 'Presentación'), tipoMecanica: 'ESTANDAR', popularHabilitada: true, expertaHabilitada: false, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin),
          ];
        break;
      case 'DISEÑO':
          plantilla = [
          CategoriaItem(controller: TextEditingController(text: 'Estética'), tipoMecanica: 'ESTANDAR', popularHabilitada: true, expertaHabilitada: true, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin),
          CategoriaItem(controller: TextEditingController(text: 'Experiencia de usuario (UX)'), tipoMecanica: 'ESTANDAR', popularHabilitada: false, expertaHabilitada: true, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin),
          ];
        break;
      case 'ACADEMICA':
          plantilla = [
          CategoriaItem(controller: TextEditingController(text: 'Eficiencia'), tipoMecanica: 'ESTANDAR', popularHabilitada: false, expertaHabilitada: true, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin),
          CategoriaItem(controller: TextEditingController(text: 'Diseño de código'), tipoMecanica: 'ESTANDAR', popularHabilitada: false, expertaHabilitada: true, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin),
          CategoriaItem(controller: TextEditingController(text: 'Impacto social'), tipoMecanica: 'ESTANDAR', popularHabilitada: true, expertaHabilitada: false, fechaInicioVotacion: _fechaInicio, fechaFinVotacion: _fechaFin),
          ];
      break;
    }
      setState(() {
        _categorias.insertAll(0, plantilla);
      });
  }

  void _removeCategoriaField(int index) {
    setState(() {
      for (var f in _categorias[index].criteriosMulti) {
        f.dispose();
      }
      _categorias[index].controller.dispose();
      _categorias.removeAt(index);
    });
  }

  // Calcula el total de pesos configurado para una categoría multicriterio
  double _totalPeso(CategoriaItem cat) {
    return cat.criteriosMulti.fold(
        0.0, (sum, f) => sum + (double.tryParse(f.pesoController.text) ?? 0.0));
  }

  Widget _buildPanelMulticriterio(int catIndex) {
    final cat = _categorias[catIndex];
    final totalPeso = _totalPeso(cat);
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
                  : () {
                      setState(() => cat.criteriosMulti.add(CriterioFilaData()));
                    },
              icon: const Icon(Icons.add, size: 16),
              label: const Text('+ Criterio', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),

        // Filas de criterios
        ...List.generate(cat.criteriosMulti.length, (i) {
          final fila = cat.criteriosMulti[i];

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
            margin: const EdgeInsets.only(bottom: 8),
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
                          onChanged: (val) {
                            setState(() {
                              if (val == '__nuevo__') {
                                fila.esPersonalizado = true;
                                fila.idCriterio = null;
                              } else {
                                fila.esPersonalizado = false;
                                fila.idCriterio = int.tryParse(val ?? '');
                              }
                            });
                          },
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
                          cat.criteriosMulti.removeAt(i);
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
                          width: 60,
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
                          width: 60,
                          child: TextField(
                            controller: fila.valorMaxController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Máx',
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

        // Contador de pesos en tiempo real
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: pesoValido ? Colors.green.shade50 : Colors.red.shade50,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
                color: pesoValido ? Colors.green.shade200 : Colors.red.shade200),
          ),
          child: Row(
            children: [
              Icon(pesoValido ? Icons.check_circle_outline : Icons.error_outline,
                  size: 16,
                  color: pesoValido ? Colors.green.shade700 : Colors.red),
              const SizedBox(width: 6),
              Text(
                'Total pesos: ${totalPeso.toStringAsFixed(0)}% / 100%'
                '${pesoValido ? '' : '  — debe ser exactamente 100%'}',
                style: TextStyle(
                    fontSize: 12,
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
    return Container(
      width: 450,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Crear Nuevo Evento',
                    style: GoogleFonts.inter(
                        fontSize: 20, fontWeight: FontWeight.w600)),
                IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context)),
              ],
            ),
            const Divider(),

            const Padding(
              padding: EdgeInsets.only(top: 15, bottom: 5),
              child: Text('Nombre del Evento',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
            TextField(
                controller: _nombreController,
                decoration: const InputDecoration(
                    hintText: 'ej. Votación Hackatón 2024',
                    border: OutlineInputBorder(),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 8))),

            const Padding(
              padding: EdgeInsets.only(top: 15, bottom: 5),
              child: Text('Descripción',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
            TextField(
                controller: _descripcionController,
                maxLines: 3,
                decoration: const InputDecoration(
                    hintText: 'Describe el propósito del evento...',
                    border: OutlineInputBorder())),

            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Inicio',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      OutlinedButton.icon(
                        onPressed: () => _seleccionarFecha(context, true),
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: Text(_fechaInicio == null
                            ? 'Elegir'
                            : '${_fechaInicio!.day.toString().padLeft(2, '0')}/${_fechaInicio!.month.toString().padLeft(2, '0')}/${_fechaInicio!.year} ${_fechaInicio!.hour.toString().padLeft(2, '0')}:${_fechaInicio!.minute.toString().padLeft(2, '0')}'),
                      )
                    ],
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Fin',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      OutlinedButton.icon(
                        onPressed: () => _seleccionarFecha(context, false),
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: Text(_fechaFin == null
                            ? 'Elegir'
                            : '${_fechaFin!.day.toString().padLeft(2, '0')}/${_fechaFin!.month.toString().padLeft(2, '0')}/${_fechaFin!.year} ${_fechaFin!.hour.toString().padLeft(2, '0')}:${_fechaFin!.minute.toString().padLeft(2, '0')}'),
                      )
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 10),

            Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    const Text('Votaciones / Categorías',
        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),

        MenuAnchor(
          builder: (context, controller, child) {
            return ElevatedButton.icon(
              onPressed: () {
                if (controller.isOpen) controller.close();
                else controller.open();
              },
              icon: const Icon(Icons.add),
              label: const Text("Añadir"),
            );
          },

          menuChildren: [
            MenuItemButton(
              onPressed: () => _addCategoriaField(),
              child: const Text('Nueva'),
            ),
            
            SubmenuButton(
              menuChildren: [
                MenuItemButton(
                  onPressed: () => _addCategoriaDesdePlantilla('ESTANDAR'),
                  child: const Text('Estándar'),
                ),
                MenuItemButton(
                  onPressed: () => _addCategoriaDesdePlantilla('DISEÑO'),
                  child: const Text('Diseño'),
                ),
                MenuItemButton(
                  onPressed: () => _addCategoriaDesdePlantilla('ACADEMICA'),
                  child: const Text('Académica'),
                ),
              ],
              child: const Text('Desde plantilla'),
            ),
          ],
        ),
      ],
    ),

            
            const Text(
                'Configura quién puede votar en cada categoría',
                style: TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 10),

            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _categorias.length,
              itemBuilder: (context, index) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _categorias[index].controller,
                                decoration: const InputDecoration(
                                  hintText: 'Nombre (ej. Mejor Diseño)',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _removeCategoriaField(index),
                            )
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: CheckboxListTile(
                                title: const Text('Popular',
                                    style: TextStyle(fontSize: 13)),
                                value: _categorias[index].popularHabilitada,
                                dense: true,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                onChanged: (val) => setState(
                                    () => _categorias[index].popularHabilitada = val!),
                              ),
                            ),
                            Expanded(
                              child: CheckboxListTile(
                                title: const Text('Experta (Jurado)',
                                    style: TextStyle(fontSize: 13)),
                                value: _categorias[index].expertaHabilitada,
                                dense: true,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                onChanged: (val) => setState(
                                    () => _categorias[index].expertaHabilitada = val!),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                  const Text("Fechas de votación", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _seleccionarFechaVotacion(context, true, _categorias[index]), 
                          icon: const Icon(Icons.calendar_today, size: 16), 
                          label: Text(_categorias[index].fechaInicioVotacion == null 
                            ? 'Inicio' 
                            : '${_categorias[index].fechaInicioVotacion!.day.toString().padLeft(2, '0')}/${_categorias[index].fechaInicioVotacion!.month.toString().padLeft(2, '0')}/${_categorias[index].fechaInicioVotacion!.year} ${_categorias[index].fechaInicioVotacion!.hour.toString().padLeft(2, '0')}:${_categorias[index].fechaInicioVotacion!.minute.toString().padLeft(2, '0')}'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _seleccionarFechaVotacion(context, false, _categorias[index]), 
                          icon: const Icon(Icons.calendar_today, size: 16), 
                          label: Text(_categorias[index].fechaFinVotacion == null 
                            ? 'Fin' 
                            : '${_categorias[index].fechaFinVotacion!.day.toString().padLeft(2, '0')}/${_categorias[index].fechaFinVotacion!.month.toString().padLeft(2, '0')}/${_categorias[index].fechaFinVotacion!.year} ${_categorias[index].fechaFinVotacion!.hour.toString().padLeft(2, '0')}:${_categorias[index].fechaFinVotacion!.minute.toString().padLeft(2, '0')}'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                        Row(
                          children: [
                            
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _categorias[index].tipoMecanica,
                                decoration: const InputDecoration(
                                    labelText: 'Mecánica',
                                    border: OutlineInputBorder(),
                                    isDense: true),
                                items: const [
                                  DropdownMenuItem(
                                      value: 'ESTANDAR',
                                      child: Text('Estándar (1-10)',
                                          style: TextStyle(fontSize: 13))),
                                  DropdownMenuItem(
                                      value: 'REPARTO',
                                      child: Text('Reparto de Puntos',
                                          style: TextStyle(fontSize: 13))),
                                  DropdownMenuItem(
                                      value: 'RANKING',
                                      child: Text('Ranking (Top 3)',
                                          style: TextStyle(fontSize: 13))),
                                  DropdownMenuItem(
                                      value: 'MULTICRITERIO',
                                      child: Text('Multicriterio',
                                          style: TextStyle(fontSize: 13))),
                                ],
                                onChanged: (val) {
                                  setState(() =>
                                      _categorias[index].tipoMecanica = val!);
                                  if (val == 'MULTICRITERIO') {
                                    _cargarCriteriosPredefinidos();
                                  }
                                },
                              ),
                            ),
                            if (_categorias[index].tipoMecanica == 'REPARTO') ...[
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _categorias[index].puntosController,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                      labelText: 'Puntos Max',
                                      border: OutlineInputBorder(),
                                      isDense: true),
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            ]
                          ],
                        ),
                        if (_categorias[index].tipoMecanica == 'MULTICRITERIO')
                          _buildPanelMulticriterio(index),
                      ],
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 30),

            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancelar',
                        style: TextStyle(color: Colors.grey))),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _guardando ? null : () async {
                    if (_nombreController.text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('El nombre del evento es requerido')));
                      return;
                    }
                    if (_fechaInicio != null &&
                        _fechaFin != null &&
                        _fechaInicio!.isAfter(_fechaFin!)) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text(
                              'La fecha de inicio no puede ser posterior a la fecha de fin'),
                          backgroundColor: Colors.red));
                      return;
                    }

                    // Validación previa de pesos multicriterio
                    for (var cat in _categorias) {
                      if (cat.tipoMecanica == 'MULTICRITERIO' &&
                          cat.controller.text.trim().isNotEmpty) {
                        if (cat.criteriosMulti.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(
                                  '"${cat.controller.text.trim()}" necesita al menos un criterio')));
                          return;
                        }
                        final total = _totalPeso(cat);
                        if ((total - 100.0).abs() > 0.01) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(
                                  'Los pesos de "${cat.controller.text.trim()}" deben sumar 100% (actual: ${total.toStringAsFixed(0)}%)')));
                          return;
                        }
                      }
                    }

                    setState(() { _guardando = true; });

                    try {
                      final nuevoEvento = await _eventoService.crearEvento(
                          _nombreController.text,
                          _descripcionController.text,
                          _fechaInicio,
                          _fechaFin);

                      if (nuevoEvento != null) {
                        for (var cat in _categorias) {
                          if (cat.controller.text.trim().isNotEmpty) {
                            int? puntosMaximos = cat.tipoMecanica == 'REPARTO'
                                ? int.tryParse(cat.puntosController.text)
                                : null;

                            if (cat.tipoMecanica == 'REPARTO' &&
                                (puntosMaximos == null || puntosMaximos <= 0)) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'Debe indicar los puntos para la categoría de Reparto')));
                              setState(() { _guardando = false; });
                              return;
                            }

                            final idVotacion = await _votacionService.crearVotacion(
                              nuevoEvento.id,
                              cat.controller.text.trim(),
                              cat.fechaInicioVotacion ?? DateTime.now(),
                              cat.fechaFinVotacion ?? DateTime.now(),
                              cat.popularHabilitada,
                              cat.expertaHabilitada,
                              cat.tipoMecanica,
                              puntosMaximos,
                            );

                            // Enlaza los criterios si la mecánica es MULTICRITERIO
                            if (cat.tipoMecanica == 'MULTICRITERIO' &&
                                cat.criteriosMulti.isNotEmpty) {
                              final criterios = cat.criteriosMulti.map((f) {
                                final peso = double.tryParse(f.pesoController.text) ?? 0;
                                if (f.esPersonalizado) {
                                  return {
                                    'nombre': f.nombreController.text.trim(),
                                    'valorMin': double.tryParse(f.valorMinController.text) ?? 0,
                                    'valorMax': double.tryParse(f.valorMaxController.text) ?? 10,
                                    'peso': peso,
                                  };
                                } else {
                                  return {
                                    'idCriterio': f.idCriterio,
                                    'peso': peso,
                                  };
                                }
                              }).toList();
                              await _votacionService.asignarCriterios(idVotacion, criterios);
                            }
                          }
                        }
                      }
                      if (mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('¡Evento guardado!')));
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text('Error: $e'),
                            backgroundColor: Colors.red));
                      }
                    } finally {
                      if (mounted) setState(() { _guardando = false; });
                    }
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white),
                  child: _guardando 
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Guardar Evento'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
