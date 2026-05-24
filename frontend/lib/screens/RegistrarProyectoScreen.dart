import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/session_manager.dart';
import '../services/evento_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';


class RegistrarProyectoScreen extends StatefulWidget {
  final int idEvento;
  final String nombreEvento;

  const RegistrarProyectoScreen({
    super.key,
    required this.idEvento,
    required this.nombreEvento,
  });

  @override
  State<RegistrarProyectoScreen> createState() =>
      _RegistrarProyectoScreenState();
}

class _RegistrarProyectoScreenState extends State<RegistrarProyectoScreen> {
  final _tituloController = TextEditingController();
  final _descripcionController = TextEditingController();
  final _eventoService = EventoService();

  bool _enviando = false;
  bool _mostrandoExito = false;
  XFile? _imageFile;
  Uint8List? _imageBytes;

  List<PlatformFile> _archivosSeleccionados = [];

  Future<File?> descargarArchivo(String url, String name) async{
    final appStorage = await getApplicationDocumentsDirectory();
    final file = File('${appStorage.path}/$name');

  

  }
  @override
  void dispose() {
    _tituloController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 80,
    );
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _imageFile = image;
        _imageBytes = bytes;
      });
    }
  }

  Future<String?> _uploadImage() async {
    if (_imageFile == null || _imageBytes == null) return null;
    try {
      final ext = _imageFile!.name.split('.').last.toLowerCase();
      // El bucket solo permite estos MIME types — especificarlo es obligatorio
      final mimeType = switch (ext) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png'           => 'image/png',
        'webp'          => 'image/webp',
        'gif'           => 'image/gif',
        _               => 'image/jpeg',
      };
      final fileName = 'proyecto_${DateTime.now().millisecondsSinceEpoch}.$ext';
      await Supabase.instance.client.storage
          .from('proyectos')
          .uploadBinary(
            fileName,
            _imageBytes!,
            fileOptions: FileOptions(contentType: mimeType),
          );
      return Supabase.instance.client.storage
          .from('proyectos')
          .getPublicUrl(fileName);
    } catch (e) {
      debugPrint('Error al subir imagen: $e');
      return null;
    }
  }

  Future<void> _registrarProyecto() async {
    if (_tituloController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El título no puede estar vacío')),
      );
      return;
    }

    setState(() => _enviando = true);

    try {
      String? imagenUrl;
      if (_imageFile != null) {
        imagenUrl = await _uploadImage();
      }

      final url = Uri.parse('http://localhost:8080/api/proyectos');
      final body = <String, dynamic>{
        'titulo': _tituloController.text.trim(),
        'descripcion': _descripcionController.text.trim(),
        'idEvento': widget.idEvento,
        if (imagenUrl != null) 'imagenUrl': imagenUrl,
      };

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          if (SessionManager.token != null)
            'Authorization': 'Bearer ${SessionManager.token}',
        },
        body: json.encode(body),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final proyectoCreado = json.decode(response.body);
        final idProyecto = proyectoCreado['id'];
        final idUsuario = SessionManager.idUsuario;
        if (idUsuario != null) {
          try {
            await _eventoService.asignarRolAUsuario(
                widget.idEvento, idUsuario, 'PARTICIPANTE');
          } catch (e) {
            debugPrint('Aviso al asignar rol: $e');
          }
          if (idProyecto != null) {
            try {
              await http.post(
                Uri.parse('http://localhost:8080/api/proyectos/$idProyecto/participantes'),
                headers: {
                  'Content-Type': 'application/json',
                  if (SessionManager.token != null)
                    'Authorization': 'Bearer ${SessionManager.token}',
                },
                body: json.encode({'idUsuario': idUsuario}),
              );
            } catch (e) {
              debugPrint('Aviso al registrar creador como participante: $e');
            }
          }
        }

        if (mounted) {
          setState(() {
            _enviando = false;
            _mostrandoExito = true;
          });
          await Future.delayed(const Duration(milliseconds: 2700));
          if (mounted) Navigator.pop(context, true);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error al registrar el proyecto'),
              backgroundColor: Color(0xFFEF4444),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al registrar el proyecto'),
            backgroundColor: Color(0xFFEF4444),
          ),
        );
      }
    } finally {
      if (mounted && !_mostrandoExito) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F4FB),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xCCFFFFFF),
                border: Border(bottom: BorderSide(color: Color(0xFFE8EBF5))),
              ),
            ),
          ),
        ),
        leading: InkWell(
          onTap: () => Navigator.pop(context),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFEEF2FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.chevron_left_rounded,
                size: 22, color: Color(0xFF6366F1)),
          ),
        ),
        title: Text(
          'Registrar Proyecto',
          style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF111827)),
        ),
      ),
      body: Stack(
        children: [
          Positioned(
            top: -80, right: -60,
            child: Container(
              width: 280, height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF6366F1).withOpacity(0.06),
              ),
            ),
          ),
          Positioned(
            bottom: 60, left: -60,
            child: Container(
              width: 220, height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF818CF8).withOpacity(0.05),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(),
                      const SizedBox(height: 20),
                      _buildImageSection(),
                      const SizedBox(height: 16),
                      _buildFormCard(),
                      const SizedBox(height: 16),
                      _buildEventoBadge(),
                      const SizedBox(height: 24),
                      _buildSubmitButton(),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_mostrandoExito) _buildSuccessOverlay(),
        ],
      ),
    );
  }

  // ─── Overlay de éxito animado ────────────────────────────────────────────────
  Widget _buildSuccessOverlay() {
    return Positioned.fill(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: Container(
          color: Colors.black.withOpacity(0.42),
          child: Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 36),
              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 44),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6366F1).withOpacity(0.22),
                    blurRadius: 60,
                    offset: const Offset(0, 24),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF6366F1), Color(0xFF2DD4BF)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.rocket_launch_rounded,
                        color: Colors.white, size: 48),
                  )
                      .animate()
                      .scale(
                          begin: const Offset(0.0, 0.0),
                          end: const Offset(1.0, 1.0),
                          duration: 700.ms,
                          curve: Curves.elasticOut)
                      .fadeIn(duration: 300.ms),
                  const SizedBox(height: 28),
                  Text(
                    '¡Proyecto lanzado!',
                    style: GoogleFonts.inter(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF111827),
                      letterSpacing: -0.5,
                    ),
                    textAlign: TextAlign.center,
                  )
                      .animate()
                      .slideY(
                          begin: 0.4,
                          end: 0.0,
                          duration: 400.ms,
                          delay: 350.ms,
                          curve: Curves.easeOut)
                      .fadeIn(duration: 300.ms, delay: 350.ms),
                  const SizedBox(height: 10),
                  Text(
                    'Tu proyecto ya participa en el evento.\n¡Mucha suerte! 🚀',
                    style: GoogleFonts.inter(
                        fontSize: 14,
                        color: const Color(0xFF6B7280),
                        height: 1.5),
                    textAlign: TextAlign.center,
                  )
                      .animate()
                      .slideY(
                          begin: 0.4,
                          end: 0.0,
                          duration: 400.ms,
                          delay: 480.ms,
                          curve: Curves.easeOut)
                      .fadeIn(duration: 300.ms, delay: 480.ms),
                  const SizedBox(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      5,
                      (i) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: const Icon(Icons.star_rounded,
                            color: Color(0xFFFBBF24), size: 22),
                      )
                          .animate(
                              delay: Duration(milliseconds: 620 + i * 90))
                          .scale(
                              begin: const Offset(0.0, 0.0),
                              end: const Offset(1.0, 1.0),
                              duration: 350.ms,
                              curve: Curves.elasticOut)
                          .fadeIn(
                              delay:
                                  Duration(milliseconds: 620 + i * 90)),
                    ),
                  ),
                ],
              ),
            )
                .animate()
                .scale(
                    begin: const Offset(0.85, 0.85),
                    end: const Offset(1.0, 1.0),
                    duration: 400.ms,
                    curve: Curves.easeOut)
                .fadeIn(duration: 300.ms),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF6366F1).withOpacity(0.35),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(Icons.rocket_launch_rounded,
              color: Colors.white, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Nuevo Proyecto',
                style: GoogleFonts.inter(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF111827),
                    letterSpacing: -0.5),
              ),
              Text(
                'Comparte tu idea con el mundo',
                style: GoogleFonts.inter(
                    fontSize: 13, color: const Color(0xFF9CA3AF)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildImageSection() {
    return GestureDetector(
      onTap: _pickImage,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        height: _imageBytes != null ? 190 : 100,
        decoration: BoxDecoration(
          color: _imageBytes != null ? null : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _imageBytes != null
                ? const Color(0xFF6366F1).withOpacity(0.35)
                : const Color(0xFFE0E7FF),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6366F1).withOpacity(0.07),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(17),
          child: _imageBytes != null ? _imagePreview() : _imagePlaceholder(),
        ),
      ),
    );
  }

  Widget _imagePreview() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.memory(_imageBytes!, fit: BoxFit.cover),
        Positioned(
          bottom: 0, left: 0, right: 0,
          child: Container(
            height: 56,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Colors.black54, Colors.transparent],
              ),
            ),
          ),
        ),
        Positioned(
          top: 10, right: 10,
          child: GestureDetector(
            onTap: () => setState(() {
              _imageFile = null;
              _imageBytes = null;
            }),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.55),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close_rounded,
                  color: Colors.white, size: 14),
            ),
          ),
        ),
        Positioned(
          bottom: 10, right: 12,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.edit_rounded, color: Colors.white, size: 12),
              const SizedBox(width: 4),
              Text('Cambiar',
                  style: GoogleFonts.inter(
                      fontSize: 11,
                      color: Colors.white,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _imagePlaceholder() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFEEF2FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.add_photo_alternate_rounded,
              color: Color(0xFF6366F1), size: 22),
        ),
        const SizedBox(width: 14),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Añadir imagen',
                  style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF6366F1))),
              Text('Opcional · toca para seleccionar',
                  style: GoogleFonts.inter(
                      fontSize: 11, color: const Color(0xFF9CA3AF))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFormCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8EBF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _formLabel('Título del proyecto', Icons.title_rounded),
          const SizedBox(height: 8),
          _styledTextField(
            controller: _tituloController,
            hint: 'Dale un nombre memorable...',
            maxLines: 1,
          ),
          const SizedBox(height: 18),
          _formLabel('Descripción', Icons.notes_rounded),
          const SizedBox(height: 8),
          _styledTextField(
            controller: _descripcionController,
            hint: 'Describe brevemente tu proyecto...',
            maxLines: 4,
          ),
        ],
      ),
    );
  }

  Widget _formLabel(String text, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 14, color: const Color(0xFF6366F1)),
        const SizedBox(width: 6),
        Text(text,
            style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF374151))),
      ],
    );
  }

  Widget _styledTextField({
    required TextEditingController controller,
    required String hint,
    required int maxLines,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF111827)),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle:
            GoogleFonts.inter(fontSize: 14, color: const Color(0xFFBEC3D4)),
        filled: true,
        fillColor: const Color(0xFFF8F9FF),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE8EBF5)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE8EBF5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5),
        ),
      ),
    );
  }

  Widget _buildEventoBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF2FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE0E7FF)),
      ),
      child: Row(
        children: [
          const Icon(Icons.event_rounded, size: 16, color: Color(0xFF6366F1)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Evento',
                    style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF6366F1))),
                const SizedBox(height: 1),
                Text(widget.nombreEvento,
                    style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF374151))),
              ],
            ),
          ),
          const Icon(Icons.lock_outline_rounded,
              size: 14, color: Color(0xFFAEB4D4)),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: _enviando ? null : _registrarProyecto,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF6366F1),
          disabledBackgroundColor: const Color(0xFF6366F1),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: _enviando
            ? const _DotsLoader()
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.rocket_launch_rounded, size: 18),
                  const SizedBox(width: 10),
                  Text(
                    'Registrar Proyecto',
                    style: GoogleFonts.inter(
                        fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
      ),
    );
  }
}

// ─── Dots loader en blanco para el botón de envío ────────────────────────────
class _DotsLoader extends StatefulWidget {
  const _DotsLoader();
  @override
  State<_DotsLoader> createState() => _DotsLoaderState();
}

class _DotsLoaderState extends State<_DotsLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
            vsync: this, duration: const Duration(milliseconds: 1100))
        ..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (i) {
          final t = (_ctrl.value + i / 3.0) % 1.0;
          final scale = 0.4 + 0.6 * math.sin(t * math.pi);
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 3),
            child: Transform.scale(
              scale: scale,
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
