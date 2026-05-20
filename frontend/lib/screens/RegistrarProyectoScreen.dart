import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/session_manager.dart';
import '../services/evento_service.dart';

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
  XFile? _imageFile;
  Uint8List? _imageBytes;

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
      final ext = _imageFile!.name.split('.').last;
      final fileName = 'proyecto_${DateTime.now().millisecondsSinceEpoch}.$ext';
      await Supabase.instance.client.storage
          .from('proyectos')
          .uploadBinary(fileName, _imageBytes!);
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
        final idUsuario = SessionManager.idUsuario;
        bool rolAsignado = false;
        if (idUsuario != null) {
          try {
            await _eventoService.asignarRolAUsuario(
                widget.idEvento, idUsuario, 'PARTICIPANTE');
            rolAsignado = true;
          } catch (e) {
            debugPrint('Aviso al asignar rol: $e');
          }
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(rolAsignado
                  ? '¡Proyecto registrado y ahora eres Participante!'
                  : '¡Proyecto registrado con éxito!'),
              backgroundColor: const Color(0xFF059669),
            ),
          );
          Navigator.pop(context);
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
      if (mounted) setState(() => _enviando = false);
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
          // Background blobs
          Positioned(
            top: -80, right: -80,
            child: Container(
              width: 320, height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF6366F1).withOpacity(0.05),
              ),
            ),
          ),
          Positioned(
            bottom: 40, left: -80,
            child: Container(
              width: 260, height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF818CF8).withOpacity(0.04),
              ),
            ),
          ),
          Positioned(
            top: 260, left: -40,
            child: Container(
              width: 180, height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF8B5CF6).withOpacity(0.03),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildImageSection(),
                  const SizedBox(height: 16),
                  _buildInfoCard(),
                  const SizedBox(height: 20),
                  _buildSubmitButton(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageSection() {
    return GestureDetector(
      onTap: _pickImage,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: _imageBytes != null ? 200 : 120,
        decoration: BoxDecoration(
          color: _imageBytes != null ? null : Colors.white.withOpacity(0.70),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _imageBytes != null
                ? const Color(0xFF6366F1).withOpacity(0.30)
                : const Color(0xFFE8EBF5),
            width: _imageBytes != null ? 1.5 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6366F1).withOpacity(0.05),
              blurRadius: 20,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: _imageBytes != null
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.memory(_imageBytes!, fit: BoxFit.cover),
                    // Remove button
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
                            color: Colors.black.withOpacity(0.50),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close_rounded,
                              color: Colors.white, size: 14),
                        ),
                      ),
                    ),
                    // Edit label
                    Positioned(
                      bottom: 10, right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.50),
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.edit_rounded,
                                color: Colors.white, size: 11),
                            const SizedBox(width: 4),
                            Text('Cambiar',
                                style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.add_photo_alternate_rounded,
                          color: Color(0xFF6366F1), size: 24),
                    ),
                    const SizedBox(height: 10),
                    Text('Añadir imagen del proyecto',
                        style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF6366F1))),
                    const SizedBox(height: 3),
                    Text('Opcional · Toca para seleccionar',
                        style: GoogleFonts.inter(
                            fontSize: 11, color: const Color(0xFF9CA3AF))),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.88),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE8EBF5)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF6366F1).withOpacity(0.05),
                blurRadius: 24,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.rocket_launch_rounded,
                        color: Color(0xFF6366F1), size: 18),
                  ),
                  const SizedBox(width: 12),
                  Text('Información del Proyecto',
                      style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF111827))),
                ],
              ),
              const SizedBox(height: 24),

              Text('Título',
                  style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF374151))),
              const SizedBox(height: 8),
              TextField(
                controller: _tituloController,
                style: GoogleFonts.inter(fontSize: 14),
                decoration: const InputDecoration(
                  hintText: 'Nombre de tu proyecto',
                  prefixIcon: Icon(Icons.title_rounded,
                      size: 18, color: Color(0xFF9CA3AF)),
                ),
              ),
              const SizedBox(height: 18),

              Text('Descripción',
                  style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF374151))),
              const SizedBox(height: 8),
              TextField(
                controller: _descripcionController,
                maxLines: 4,
                style: GoogleFonts.inter(fontSize: 14),
                decoration: const InputDecoration(
                  hintText: 'Describe brevemente tu proyecto...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 18),

              Text('Evento',
                  style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF374151))),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.event_rounded,
                        size: 16, color: Color(0xFF9CA3AF)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(widget.nombreEvento,
                          style: GoogleFonts.inter(
                              fontSize: 14, color: const Color(0xFF6B7280))),
                    ),
                    const Icon(Icons.lock_outline_rounded,
                        size: 14, color: Color(0xFFD1D5DB)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      height: 52,
      child: ElevatedButton.icon(
        onPressed: _enviando ? null : _registrarProyecto,
        icon: _enviando
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2))
            : const Icon(Icons.rocket_launch_rounded, size: 18),
        label: Text(
          _enviando ? 'Registrando...' : 'Registrar Proyecto',
          style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
