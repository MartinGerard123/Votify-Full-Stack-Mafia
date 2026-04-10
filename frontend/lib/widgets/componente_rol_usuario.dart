import 'package:flutter/material.dart';
import '../services/evento_service.dart';

class ComponenteRolUsuario extends StatefulWidget {
  final int idParticipante;
  final String rolActual;

  const ComponenteRolUsuario({
    super.key,
    required this.idParticipante,
    required this.rolActual,
  });

  @override
  State<ComponenteRolUsuario> createState() => _ComponenteRolUsuarioState();
}

class _ComponenteRolUsuarioState extends State<ComponenteRolUsuario> {
  final _eventoService = EventoService();
  late String _rolSeleccionado;
  bool _estaGuardando = false;

  // Lista de roles permitidos (deben coincidir con tu base de datos)
  final List<String> _roles = [
    'ADMINISTRADOR',
    'ORGANIZADOR',
    'JURADO',
    'PARTICIPANTE'
  ];

  @override
  void initState() {
    super.initState();
    // Aseguramos que el rol actual esté en mayúsculas para que coincida con la lista
    _rolSeleccionado = widget.rolActual.toUpperCase();
  }

  Future<void> _cambiarRol(String? nuevoRol) async {
    if (nuevoRol == null || nuevoRol == _rolSeleccionado) return;

    setState(() {
      _estaGuardando = true;
    });

    try {
      await _eventoService.actualizarRolParticipante(widget.idParticipante, nuevoRol);
      setState(() {
        _rolSeleccionado = nuevoRol;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rol actualizado'), duration: Duration(seconds: 1)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al actualizar'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _estaGuardando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: Colors.grey[100],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _rolSeleccionado,
          icon: _estaGuardando 
            ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.arrow_drop_down),
          disabledHint: Text(_rolSeleccionado),
          items: _roles.map((String rol) {
            return DropdownMenuItem<String>(
              value: rol,
              child: Text(
                rol,
                style: const TextStyle(fontSize: 13),
              ),
            );
          }).toList(),
          onChanged: _estaGuardando ? null : _cambiarRol,
        ),
      ),
    );
  }
}