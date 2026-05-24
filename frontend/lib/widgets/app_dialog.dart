import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Muestra un diálogo elegante en el centro de la pantalla,
/// reemplazando los SnackBars que aparecían desde abajo.
Future<void> mostrarAlerta(
  BuildContext context,
  String mensaje, {
  bool esError = false,
  bool esExito = false,
  String? titulo,
}) {
  if (!context.mounted) return Future.value();
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withOpacity(0.15),
    barrierDismissible: true,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.97),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 40,
                offset: const Offset(0, 20),
              )
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: esError
                      ? const Color(0xFFFEF2F2)
                      : esExito
                          ? const Color(0xFFECFDF5)
                          : const Color(0xFFFFFBEB),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  esError
                      ? Icons.error_outline_rounded
                      : esExito
                          ? Icons.check_circle_outline_rounded
                          : Icons.warning_amber_rounded,
                  color: esError
                      ? const Color(0xFFEF4444)
                      : esExito
                          ? const Color(0xFF10B981)
                          : const Color(0xFFD97706),
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                titulo ??
                    (esError
                        ? 'Algo salió mal'
                        : esExito
                            ? '¡Listo!'
                            : 'Atención'),
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF111827),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                mensaje,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: const Color(0xFF6B7280),
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 22),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: esError
                      ? const Color(0xFFEF4444)
                      : esExito
                          ? const Color(0xFF10B981)
                          : const Color(0xFF111827),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                  elevation: 0,
                ),
                child: Text(
                  'Entendido',
                  style: GoogleFonts.inter(
                      fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Muestra un diálogo de confirmación (ej. para cerrar sesión)
Future<bool?> mostrarConfirmacion(
  BuildContext context,
  String mensaje, {
  String? titulo,
  String textoConfirmar = 'Confirmar',
  String textoCancelar = 'Cancelar',
  Color colorConfirmar = const Color(0xFFEF4444),
  IconData icono = Icons.help_outline_rounded,
  Color colorIcono = const Color(0xFFEF4444),
  Color colorFondoIcono = const Color(0xFFFEF2F2),
  bool isDark = false,
}) {
  if (!context.mounted) return Future.value(false);
  return showDialog<bool>(
    context: context,
    barrierColor: isDark ? Colors.black.withOpacity(0.6) : Colors.black.withOpacity(0.15),
    barrierDismissible: true,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF111827).withOpacity(0.95) : Colors.white.withOpacity(0.97),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: isDark ? Colors.white.withOpacity(0.1) : Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.3 : 0.08),
                blurRadius: 40,
                offset: const Offset(0, 20),
              )
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark ? colorConfirmar.withOpacity(0.15) : colorFondoIcono,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icono,
                  color: isDark ? colorConfirmar : colorIcono,
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                titulo ?? 'Confirmación',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF111827),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                mensaje,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: isDark ? Colors.white.withOpacity(0.7) : const Color(0xFF6B7280),
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    style: TextButton.styleFrom(
                      foregroundColor: isDark ? Colors.white.withOpacity(0.6) : const Color(0xFF6B7280),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                    child: Text(
                      textoCancelar,
                      style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorConfirmar,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      elevation: 0,
                    ),
                    child: Text(
                      textoConfirmar,
                      style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
