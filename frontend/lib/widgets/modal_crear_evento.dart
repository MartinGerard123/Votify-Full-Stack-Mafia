import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/evento_service.dart';

class ModalCrearEvento extends StatefulWidget {
  const ModalCrearEvento({super.key});

  @override
  State<ModalCrearEvento> createState() => _ModalCrearEventoState();
}

class _ModalCrearEventoState extends State<ModalCrearEvento> {
  final _eventoService = EventoService();
  
  // Controladores para los campos de texto
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _descripcionController = TextEditingController();

  // Variables para las fechas
  DateTime? _fechaInicio;
  DateTime? _fechaFin;

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  // Función para abrir el selector de fecha de Flutter
  Future<void> _seleccionarFecha(BuildContext context, bool esInicio) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2050),
    );
    if (picked != null) {
      setState(() {
        if (esInicio) {
          _fechaInicio = picked;
        } else {
          _fechaFin = picked;
        }
      });
    }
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
      child: Column(
        mainAxisSize: MainAxisSize.min, // Se ajusta al contenido
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // CABECERA
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Crear Nuevo Evento',
                style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(),
          
          // NOMBRE
          const Padding(
            padding: EdgeInsets.only(top: 15, bottom: 5),
            child: Text('Nombre del Evento', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
          TextField(
            controller: _nombreController,
            decoration: const InputDecoration(
              hintText: 'ej. Votación Hackatón 2024',
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),

          // DESCRIPCIÓN
          const Padding(
            padding: EdgeInsets.only(top: 15, bottom: 5),
            child: Text('Descripción', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
          TextField(
            controller: _descripcionController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Describe el propósito del evento...',
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 20),

          // FECHAS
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
                      label: Text(_fechaInicio == null 
                        ? 'Elegir' 
                        : '${_fechaInicio!.day}/${_fechaInicio!.month}/${_fechaInicio!.year}'),
                    ),
                  ],
                ),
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
                      label: Text(_fechaFin == null 
                        ? 'Elegir' 
                        : '${_fechaFin!.day}/${_fechaFin!.month}/${_fechaFin!.year}'),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 30),

          // BOTONES ACCIÓN
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: () async {
                  if (_nombreController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('El nombre del evento es requerido')),
                    );
                    return;
                  }
                  
                  try {
                    await _eventoService.crearEvento(
                      _nombreController.text, 
                      _descripcionController.text,
                      _fechaInicio, // Ahora pasamos las fechas
                      _fechaFin,
                    );
                    
                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('¡Evento creado exitosamente!')),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error al crear evento: $e')),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Guardar Evento'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}