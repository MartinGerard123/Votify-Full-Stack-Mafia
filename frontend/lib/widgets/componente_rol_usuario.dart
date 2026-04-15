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
  String? _rolSeleccionado;
  bool _estaGuardando = false;

  final List<String> _roles = [
    'Administrador',
    'Organizador',
    'Jurado',
    'Participante'
  ];

  // Normaliza el nombre del rol para evitar problemas de capitalización.
  String _normalizarRol(String rol) {
    try {
      return _roles.firstWhere(
        (r) => r.toLowerCase() == rol.toLowerCase()
      );
    } catch (e) {
      return 'Participante';
    }
  }

  @override
  void initState() {
    super.initState();
    _rolSeleccionado = _normalizarRol(widget.rolActual);
  }

  Future<void> _cambiarRol(String? nuevoRol) async {
    if (nuevoRol == null || nuevoRol == _rolSeleccionado) return;

    setState(() => _estaGuardando = true);

    try {
      await _eventoService.actualizarRolParticipante(widget.idParticipante, nuevoRol);
      setState(() => _rolSeleccionado = nuevoRol);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rol actualizado'), duration: Duration(seconds: 1)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al actualizar: ${e.toString().replaceAll('Exception: ', '')}'), 
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _estaGuardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.black12),
        color: Colors.white,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _rolSeleccionado,
        // Establece el icono de carga al realizar una petición.
          icon: _estaGuardando 
            ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.arrow_drop_down),
          items: _roles.map((String rol) {
            return DropdownMenuItem<String>(
              value: rol,
              child: Text(rol, style: const TextStyle(fontSize: 13)),
            );
          }).toList(),
          onChanged: _estaGuardando ? null : _cambiarRol,
        ),
      ),
    );
  }
}