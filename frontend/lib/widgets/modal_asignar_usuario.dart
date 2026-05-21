import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/evento_service.dart';
import '../widgets/app_dialog.dart';

class ModalAsignarUsuario extends StatefulWidget {
  final int idEvento;
  const ModalAsignarUsuario({super.key, required this.idEvento});

  @override
  State<ModalAsignarUsuario> createState() => _ModalAsignarUsuarioState();
}

class _ModalAsignarUsuarioState extends State<ModalAsignarUsuario> {
  final _eventoService = EventoService();
  final _emailController = TextEditingController();

  final List<Map<String, dynamic>> _roles = [
    {'value': 'Organizador', 'icon': Icons.manage_accounts_rounded, 'color': const Color(0xFF6366F1), 'bg': const Color(0xFFEEF2FF)},
    {'value': 'Jurado',       'icon': Icons.gavel_rounded,           'color': const Color(0xFFD97706), 'bg': const Color(0xFFFFFBEB)},
    {'value': 'Participante', 'icon': Icons.person_rounded,          'color': const Color(0xFF059669), 'bg': const Color(0xFFECFDF5)},
    {'value': 'Público',      'icon': Icons.people_rounded,          'color': const Color(0xFF0EA5E9), 'bg': const Color(0xFFEFF6FF)},
  ];

  String _rolSeleccionado = 'Participante';
  bool _cargando = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _asignar() async {
    if (_emailController.text.isEmpty) {
      mostrarAlerta(context, 'Por favor ingresa un email.', esError: true);
      return;
    }

    setState(() => _cargando = true);
    try {
      await _eventoService.asignarParticipante(
        widget.idEvento,
        _emailController.text.trim(),
        _rolSeleccionado,
      );

      if (mounted) {
        await mostrarAlerta(context, '¡Usuario asignado correctamente!', esExito: true);
        if (mounted) {
          Navigator.pop(context, true);
        }
      }
    } catch (e) {
      if (mounted) {
        String errorMsg = e.toString();
        if (errorMsg.contains('el usuario no existe') || errorMsg.contains('404')) {
          mostrarAlerta(context, 'El correo electrónico ingresado no está registrado en la aplicación.', titulo: 'Usuario no encontrado', esError: true);
        } else if (errorMsg.contains('ya es participante') || errorMsg.contains('ya está participando') || errorMsg.contains('409') || errorMsg.toLowerCase().contains('ya existe') || errorMsg.toLowerCase().contains('already')) {
          mostrarAlerta(context, 'El usuario que intentas añadir ya está participando en este evento.', titulo: 'Usuario ya participa', esError: true);
        } else {
          mostrarAlerta(context, 'No se pudo añadir al usuario.\n\nDetalle: $errorMsg', titulo: 'Error al asignar', esError: true);
        }
      }
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.95),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF6366F1).withOpacity(0.10),
                blurRadius: 40,
                offset: const Offset(0, -8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5E7EB),
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF2FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.person_add_rounded, color: Color(0xFF6366F1), size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Añadir Participante',
                                style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w700, color: const Color(0xFF111827)),
                              ),
                              Text(
                                'Asigna un usuario a este evento',
                                style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF6B7280)),
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: () => Navigator.pop(context),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.close_rounded, size: 18, color: Color(0xFF6B7280)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Email field
                    Text(
                      'Correo electrónico',
                      style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: const Color(0xFF374151)),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      style: GoogleFonts.inter(fontSize: 14),
                      decoration: const InputDecoration(
                        hintText: 'usuario@ejemplo.com',
                        prefixIcon: Icon(Icons.email_outlined, size: 18, color: Color(0xFF9CA3AF)),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Role selection
                    Text(
                      'Rol en el evento',
                      style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: const Color(0xFF374151)),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _roles.map((rol) {
                        final isSelected = _rolSeleccionado == rol['value'];
                        return GestureDetector(
                          onTap: () => setState(() => _rolSeleccionado = rol['value'] as String),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: isSelected ? (rol['bg'] as Color) : const Color(0xFFF9FAFB),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected ? (rol['color'] as Color) : const Color(0xFFE5E7EB),
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  rol['icon'] as IconData,
                                  size: 15,
                                  color: isSelected ? (rol['color'] as Color) : const Color(0xFF9CA3AF),
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  rol['value'] as String,
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: isSelected ? (rol['color'] as Color) : const Color(0xFF6B7280),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 28),

                    // Action buttons (NOT stretched)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancelar'),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton.icon(
                          onPressed: _cargando ? null : _asignar,
                          icon: _cargando
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Icon(Icons.person_add_rounded, size: 16),
                          label: const Text('Asignar'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
