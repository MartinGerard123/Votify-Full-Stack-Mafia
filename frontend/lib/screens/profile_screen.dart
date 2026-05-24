import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/session_manager.dart';
import '../services/auth_service.dart';
import '../widgets/app_dialog.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final _authService = AuthService();
  bool _isLoading = false;
  String? _avatarUrl;
  XFile? _imageFile;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isSaved = false;

  @override
  void initState() {
    super.initState();
    _nombreController.text = SessionManager.nombre ?? '';
    _avatarUrl = SessionManager.avatarUrl;
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool _hasUnsavedChanges() {
    if (_isSaved) return false;
    final nombreOriginal = SessionManager.nombre ?? '';
    if (_nombreController.text != nombreOriginal) return true;
    if (_passwordController.text.isNotEmpty) return true;
    if (_confirmPasswordController.text.isNotEmpty) return true;
    if (_imageFile != null) return true;
    return false;
  }

  Future<void> _pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 80);
      if (image != null) {
        setState(() { _imageFile = image; });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al abrir la galería: $e')));
    }
  }

  Future<String?> _uploadImageToSupabase() async {
    if (_imageFile == null) return _avatarUrl;
    try {
      final fileName = 'avatar_${SessionManager.idUsuario}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final bytes = await _imageFile!.readAsBytes();
      await Supabase.instance.client.storage.from('avatars').uploadBinary(fileName, bytes);
      final publicUrl = Supabase.instance.client.storage.from('avatars').getPublicUrl(fileName);
      return publicUrl;
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al subir imagen: $e')));
      return _avatarUrl;
    }
  }

  Future<void> _guardarPerfil() async {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() => _isLoading = true);
      try {
        final uploadedUrl = await _uploadImageToSupabase();
        String? newPass = _passwordController.text.isNotEmpty ? _passwordController.text : null;
        await _authService.updateProfile(SessionManager.idUsuario!, _nombreController.text, newPass, uploadedUrl);
        await SessionManager.login(SessionManager.idUsuario!, _nombreController.text, SessionManager.token!, avatar: uploadedUrl);

        if (mounted) {
          _isSaved = true;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Perfil actualizado con éxito'), backgroundColor: Color(0xFF059669)),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: const Color(0xFFEF4444)),
        );
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  void _cerrarSesion() async {
    final confirmar = await mostrarConfirmacion(
      context,
      '¿Estás seguro de que quieres cerrar sesión?',
      titulo: 'Cerrar Sesión',
      textoConfirmar: 'Cerrar sesión',
      icono: Icons.logout_rounded,
    );

    if (confirmar != true) return;

    _isSaved = true; // Evitamos mostrar el mensaje de descarte al cerrar sesión deliberadamente
    await SessionManager.logout();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        if (!_hasUnsavedChanges()) return true;

        final confirmar = await mostrarConfirmacion(
          context,
          'Tienes cambios sin guardar. ¿Seguro que quieres salir y descartarlos?',
          titulo: 'Cambios pendientes',
          textoConfirmar: 'Descartar y salir',
          icono: Icons.warning_amber_rounded,
        );

        return confirmar == true;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF2F4FB),
        appBar: AppBar(
          title: Text('Mi Perfil', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600)),
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF111827),
          elevation: 0,
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, color: Color(0xFFE8EBF5)),
          ),
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              width: 440,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE8EBF5)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6366F1).withOpacity(0.06),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    // Avatar section
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFEEF2FF), Color(0xFFF5F3FF)],
                        ),
                        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                      ),
                      child: Column(
                        children: [
                          Stack(
                            alignment: Alignment.bottomRight,
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF6366F1).withOpacity(0.20),
                                      blurRadius: 20,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: CircleAvatar(
                                  radius: 52,
                                  backgroundColor: const Color(0xFFEEF2FF),
                                  backgroundImage: _imageFile != null
                                      ? (kIsWeb
                                          ? NetworkImage(_imageFile!.path)
                                          : FileImage(File(_imageFile!.path))) as ImageProvider
                                      : (_avatarUrl != null && _avatarUrl!.isNotEmpty
                                          ? NetworkImage(_avatarUrl!)
                                          : const NetworkImage('https://ui-avatars.com/api/?name=User&background=EEF2FF&color=6366F1')),
                                  onBackgroundImageError: (error, stackTrace) {},
                                ),
                              ),
                              GestureDetector(
                                onTap: _pickImage,
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF6366F1),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF6366F1).withOpacity(0.30),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                  child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 16),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            SessionManager.nombre ?? 'Usuario',
                            style: GoogleFonts.inter(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF111827),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Edita tu perfil',
                            style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF6B7280)),
                          ),
                        ],
                      ),
                    ),
  
                    // Form section
                    Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _fieldLabel('Nombre completo'),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _nombreController,
                            style: GoogleFonts.inter(fontSize: 14),
                            decoration: InputDecoration(
                              hintText: 'Tu nombre',
                              hintStyle: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF9CA3AF)),
                              prefixIcon: const Icon(Icons.person_outline_rounded, size: 18, color: Color(0xFF9CA3AF)),
                              filled: true,
                              fillColor: const Color(0xFFF9FAFB),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE5E7EB), width: 1.2)),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5)),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                            ),
                            validator: (value) => (value?.trim().isEmpty ?? true) ? 'El nombre no puede estar vacío' : null,
                          ),
                          const SizedBox(height: 20),
                          _fieldLabel('Nueva contraseña'),
                          const SizedBox(height: 4),
                          Text('Déjalo en blanco para mantener la actual', style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF9CA3AF))),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _passwordController,
                            style: GoogleFonts.inter(fontSize: 14),
                            decoration: InputDecoration(
                              hintText: '••••••••',
                              hintStyle: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF9CA3AF)),
                              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18, color: Color(0xFF9CA3AF)),
                              suffixIcon: IconButton(
                                icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18, color: const Color(0xFF9CA3AF)),
                                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF9FAFB),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE5E7EB), width: 1.2)),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5)),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                            ),
                            obscureText: _obscurePassword,
                            validator: (value) {
                              if (value != null && value.isNotEmpty && value.length < 6) return 'Mínimo 6 caracteres';
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          _fieldLabel('Verificar contraseña'),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _confirmPasswordController,
                            style: GoogleFonts.inter(fontSize: 14),
                            decoration: InputDecoration(
                              hintText: '••••••••',
                              hintStyle: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF9CA3AF)),
                              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18, color: Color(0xFF9CA3AF)),
                              suffixIcon: IconButton(
                                icon: Icon(_obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18, color: const Color(0xFF9CA3AF)),
                                onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF9FAFB),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE5E7EB), width: 1.2)),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5)),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                            ),
                            obscureText: _obscureConfirm,
                            validator: (value) {
                              if (_passwordController.text.isNotEmpty && value != _passwordController.text) {
                                return 'Las contraseñas no coinciden';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 28),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _guardarPerfil,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF6366F1),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
                              ),
                              child: _isLoading
                                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                  : Text('Guardar Cambios', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600)),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFFEF4444),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: _cerrarSesion,
                              icon: const Icon(Icons.logout_rounded, size: 18),
                              label: Text('Cerrar Sesión', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: const Color(0xFF374151)),
    );
  }
}
