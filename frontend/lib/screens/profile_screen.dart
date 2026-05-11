import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/session_manager.dart';
import '../services/auth_service.dart';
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
  
  final _authService = AuthService();
  bool _isLoading = false;
  String? _avatarUrl;
  XFile? _imageFile; // Cambiamos File por XFile para compatibilidad multiplataforma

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
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 80);
      
      if (image != null) {
        setState(() {
          _imageFile = image;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al abrir la galería: $e')));
    }
  }

  Future<String?> _uploadImageToSupabase() async {
    if (_imageFile == null) return _avatarUrl; // Si no seleccionó nueva foto, mantenemos la anterior
    
    try {
      final fileName = 'avatar_${SessionManager.idUsuario}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      // Asume que tienes un bucket llamado 'avatars' en Supabase configurado como público
      final bytes = await _imageFile!.readAsBytes(); // Extraemos los bytes
      // Usamos uploadBinary en lugar de upload para que funcione en Web y Móvil sin problemas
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
        // 1. Subir la imagen a Supabase (si hay una nueva)
        final uploadedUrl = await _uploadImageToSupabase();

        // 2. Enviar actualización al backend Spring Boot
        String? newPass = _passwordController.text.isNotEmpty ? _passwordController.text : null;
        await _authService.updateProfile(SessionManager.idUsuario!, _nombreController.text, newPass, uploadedUrl);

        // 3. Actualizar la sesión local
        await SessionManager.login(SessionManager.idUsuario!, _nombreController.text, SessionManager.token!, avatar: uploadedUrl);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Perfil actualizado con éxito'), backgroundColor: Colors.green));
          Navigator.pop(context);
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  void _cerrarSesion() async {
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
    return Scaffold(
      backgroundColor: const Color(0xFFF1F4F8),
      appBar: AppBar(
        title: const Text('Mi Perfil', style: TextStyle(color: Colors.black87)),
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            width: 400,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 60,
                        backgroundColor: Colors.blue.shade50,
                        backgroundImage: _imageFile != null
                            // Si es Web usamos NetworkImage, si es móvil usamos FileImage
                            ? (kIsWeb ? NetworkImage(_imageFile!.path) : FileImage(File(_imageFile!.path))) as ImageProvider
                            : (_avatarUrl != null && _avatarUrl!.isNotEmpty ? NetworkImage(_avatarUrl!) : const NetworkImage('https://ui-avatars.com/api/?name=User')),
                        onBackgroundImageError: (error, stackTrace) {
                          // Ignore image loading errors to prevent crash
                        },
                      ),
                      Container(
                        decoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
                        child: IconButton(
                          icon: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                          onPressed: _pickImage,
                        ),
                      )
                    ],
                  ),
                  const SizedBox(height: 30),
                  TextFormField(
                    controller: _nombreController,
                    decoration: const InputDecoration(labelText: 'Nombre completo', border: OutlineInputBorder(), prefixIcon: Icon(Icons.person_outline)),
                    validator: (value) => (value?.trim().isEmpty ?? true) ? 'El nombre no puede estar vacío' : null,
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _passwordController,
                    decoration: const InputDecoration(
                      labelText: 'Nueva contraseña (Opcional)', 
                      hintText: 'Déjalo en blanco para no cambiarla',
                      border: OutlineInputBorder(), 
                      prefixIcon: Icon(Icons.lock_outline)
                    ),
                    obscureText: true,
                    validator: (value) {
                      if (value != null && value.isNotEmpty && value.length < 6) return 'Debe tener al menos 6 caracteres';
                      return null;
                    },
                  ),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), backgroundColor: Colors.blue, foregroundColor: Colors.white),
                      onPressed: _isLoading ? null : _guardarPerfil,
                      child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('Guardar Cambios'),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextButton.icon(
                    onPressed: _cerrarSesion,
                    icon: const Icon(Icons.logout, color: Colors.red),
                    label: const Text('Cerrar Sesión', style: TextStyle(color: Colors.red)),
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}