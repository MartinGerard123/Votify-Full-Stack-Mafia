import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/evento_service.dart';

class ModalAsignarUsuario extends StatefulWidget {
  final int idEvento;
  const ModalAsignarUsuario({super.key, required this.idEvento});

  @override
  State<ModalAsignarUsuario> createState() => _ModalAsignarUsuarioState();
}

class _ModalAsignarUsuarioState extends State<ModalAsignarUsuario> {
  final _eventoService = EventoService();
  final _emailController = TextEditingController();
  
  // Lista de roles (ajustada a tu base de datos)
  // Dentro de _ModalAsignarUsuarioState, cambia la lista de roles a esta:
  final List<String> _roles = [
    'Administrador', 
    'Organizador', 
    'Jurado', 
    'Participante'
  ];

  // Y asegúrate de que el valor inicial sea uno de esos:
  String _rolSeleccionado = 'Participante';

  bool _cargando = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _asignar() async {
    if (_emailController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor ingresa un email')),
      );
      return;
    }

    setState(() => _cargando = true);
    try {
      await _eventoService.asignarParticipante(
        widget.idEvento, 
        _emailController.text.trim(), 
        _rolSeleccionado
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('¡Usuario asignado correctamente!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 450,
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // CABECERA
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Asignar Nuevo Usuario',
                style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(),

          // CAMPO EMAIL
          const Padding(
            padding: EdgeInsets.only(top: 20, bottom: 8),
            child: Text('Correo electrónico del usuario', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              hintText: 'ejemplo@correo.com',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.email_outlined),
            ),
          ),

          // DESPLEGABLE ROL
          const Padding(
            padding: EdgeInsets.only(top: 20, bottom: 8),
            child: Text('Rol en el evento', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
          DropdownButtonFormField<String>(
            value: _rolSeleccionado,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            items: _roles.map((rol) => DropdownMenuItem(
              value: rol,
              child: Text(rol),
            )).toList(),
            onChanged: (val) => setState(() => _rolSeleccionado = val!),
          ),

          const SizedBox(height: 40),

          // BOTONES
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: _cargando ? null : _asignar,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                ),
                child: _cargando 
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Asignar'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}