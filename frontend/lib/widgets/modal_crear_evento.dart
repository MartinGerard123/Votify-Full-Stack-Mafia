import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/evento_service.dart';
import '../services/votacion_service.dart';

// Almacena y controla el estado de cada categoría a crear.
class CategoriaItem {
  TextEditingController controller;
  bool popularHabilitada;
  bool expertaHabilitada;
  String tipoMecanica;
  TextEditingController puntosController;

  CategoriaItem({
    required this.controller,
    this.popularHabilitada = true, 
    this.expertaHabilitada = false,
    this.tipoMecanica = 'ESTANDAR',
    TextEditingController? puntosController,
  }) : puntosController = puntosController ?? TextEditingController();
}

class ModalCrearEvento extends StatefulWidget {
  const ModalCrearEvento({super.key});

  @override
  State<ModalCrearEvento> createState() => _ModalCrearEventoState();
}

class _ModalCrearEventoState extends State<ModalCrearEvento> {
  final _eventoService = EventoService();
  final _votacionService = VotacionService();
  
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _descripcionController = TextEditingController();

  DateTime? _fechaInicio;
  DateTime? _fechaFin;

  final List<CategoriaItem> _categorias = [];

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    for (var cat in _categorias) {
      cat.controller.dispose();
      cat.puntosController.dispose();
    }
    super.dispose();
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

        // Validar ANTES de actualizar la interfaz
        DateTime? nuevaInicio = esInicio ? dateTimeCompleto : _fechaInicio;
        DateTime? nuevaFin = esInicio ? _fechaFin : dateTimeCompleto;
        
        if (nuevaInicio != null && nuevaFin != null && nuevaInicio.isAfter(nuevaFin)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La fecha de inicio no puede ser posterior a la fecha de fin'), backgroundColor: Colors.red));
          return;
        }

        setState(() {
          if (esInicio) _fechaInicio = dateTimeCompleto; else _fechaFin = dateTimeCompleto;
        });
      }
    }
  }

  void _addCategoriaField() {
    setState(() {
      _categorias.add(CategoriaItem(controller: TextEditingController()));
    });
  }

  void _removeCategoriaField(int index) {
    setState(() {
      _categorias[index].controller.dispose();
      _categorias.removeAt(index);
    });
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
                Text('Crear Nuevo Evento', style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w600)),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const Divider(),
            
            const Padding(
              padding: EdgeInsets.only(top: 15, bottom: 5),
              child: Text('Nombre del Evento', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
            TextField(controller: _nombreController, decoration: const InputDecoration(hintText: 'ej. Votación Hackatón 2024', border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8))),

            const Padding(
              padding: EdgeInsets.only(top: 15, bottom: 5),
              child: Text('Descripción', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
            TextField(controller: _descripcionController, maxLines: 3, decoration: const InputDecoration(hintText: 'Describe el propósito del evento...', border: OutlineInputBorder())),

            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start, 
                    children: [
                      const Text('Inicio', style: TextStyle(fontWeight: FontWeight.w600)), 
                      OutlinedButton.icon(
                        onPressed: () => _seleccionarFecha(context, true), 
                        icon: const Icon(Icons.calendar_today, size: 16), 
                        label: Text(_fechaInicio == null ? 'Elegir' : '${_fechaInicio!.day.toString().padLeft(2, '0')}/${_fechaInicio!.month.toString().padLeft(2, '0')}/${_fechaInicio!.year} ${_fechaInicio!.hour.toString().padLeft(2, '0')}:${_fechaInicio!.minute.toString().padLeft(2, '0')}'),
                      )
                    ]
                  )
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start, 
                    children: [
                      const Text('Fin', style: TextStyle(fontWeight: FontWeight.w600)), 
                      OutlinedButton.icon(
                        onPressed: () => _seleccionarFecha(context, false), 
                        icon: const Icon(Icons.calendar_today, size: 16), 
                        label: Text(_fechaFin == null ? 'Elegir' : '${_fechaFin!.day.toString().padLeft(2, '0')}/${_fechaFin!.month.toString().padLeft(2, '0')}/${_fechaFin!.year} ${_fechaFin!.hour.toString().padLeft(2, '0')}:${_fechaFin!.minute.toString().padLeft(2, '0')}'),
                      )
                    ]
                  )
                ),
              ],
            ),

            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 10),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Votaciones / Categorías', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                TextButton.icon(
                  onPressed: _addCategoriaField,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Añadir'),
                )
              ],
            ),
            const Text('Configura quién puede votar en cada categoría', style: TextStyle(fontSize: 12, color: Colors.grey)),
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
                                title: const Text('Popular', style: TextStyle(fontSize: 13)),
                                value: _categorias[index].popularHabilitada,
                                dense: true,
                                controlAffinity: ListTileControlAffinity.leading,
                                onChanged: (val) => setState(() => _categorias[index].popularHabilitada = val!),
                              ),
                            ),
                            Expanded(
                              child: CheckboxListTile(
                                title: const Text('Experta (Jurado)', style: TextStyle(fontSize: 13)),
                                value: _categorias[index].expertaHabilitada,
                                dense: true,
                                controlAffinity: ListTileControlAffinity.leading,
                                onChanged: (val) => setState(() => _categorias[index].expertaHabilitada = val!),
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
                                decoration: const InputDecoration(labelText: 'Mecánica', border: OutlineInputBorder(), isDense: true),
                                items: const [
                                  DropdownMenuItem(value: 'ESTANDAR', child: Text('Estándar (1-10)', style: TextStyle(fontSize: 13))),
                                  DropdownMenuItem(value: 'REPARTO', child: Text('Reparto de Puntos', style: TextStyle(fontSize: 13))),
                                  DropdownMenuItem(value: 'RANKING', child: Text('Ranking (Top 3)', style: TextStyle(fontSize: 13))),
                                ],
                                onChanged: (val) => setState(() => _categorias[index].tipoMecanica = val!),
                              ),
                            ),
                            if (_categorias[index].tipoMecanica == 'REPARTO') ...[
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _categorias[index].puntosController,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(labelText: 'Puntos Max', border: OutlineInputBorder(), isDense: true),
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            ]
                          ],
                        )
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
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar', style: TextStyle(color: Colors.grey))),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: () async {
                    if (_nombreController.text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('El nombre del evento es requerido')));
                      return;
                    }
                    if (_fechaInicio != null && _fechaFin != null && _fechaInicio!.isAfter(_fechaFin!)) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La fecha de inicio no puede ser posterior a la fecha de fin'), backgroundColor: Colors.red));
                      return;
                    }
                    try {
                      final nuevoEvento = await _eventoService.crearEvento(_nombreController.text, _descripcionController.text, _fechaInicio, _fechaFin);
                      
                      if (nuevoEvento != null) {
                        for (var cat in _categorias) {
                          if (cat.controller.text.trim().isNotEmpty) {
                            int? puntosMaximos = cat.tipoMecanica == 'REPARTO' ? int.tryParse(cat.puntosController.text) : null;
                            
                            if (cat.tipoMecanica == 'REPARTO' && (puntosMaximos == null || puntosMaximos <= 0)) {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Debe indicar los puntos para la categoría de Reparto')));
                              return;
                            }
                            
                            await _votacionService.crearVotacion(
                              nuevoEvento.id, 
                              cat.controller.text.trim(),
                              cat.popularHabilitada,
                              cat.expertaHabilitada,
                              cat.tipoMecanica,
                              puntosMaximos
                            );
                          }
                        }
                      }
                      if (mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('¡Evento guardado!')));
                      }
                    } catch (e) {
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                  child: const Text('Guardar Evento'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}