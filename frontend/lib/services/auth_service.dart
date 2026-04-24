import 'dart:convert';
import 'package:http/http.dart' as http;
import 'session_manager.dart';

class AuthService {
  // ATENCIÓN: Si usas Emulador Android, cambia localhost por 10.0.2.2
  final String _baseUrl = 'http://localhost:8080/api'; 

  Future<Map<String, dynamic>> login(String email, String password) async {
    final url = Uri.parse('$_baseUrl/login');
    
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Credenciales incorrectas o usuario no registrado.');
      }
    } catch (e) {
      throw Exception('Problema de conexión con el servidor: $e');
    }
  }

  Future<void> register(String nombre, String email, String password) async {
    final url = Uri.parse('$_baseUrl/register');
    
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nombre': nombre,
          'email': email,
          'password': password,
        }),
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('El correo ya está en uso o hubo un error.');
      }
    } catch (e) {
      throw Exception('Problema de conexión con el servidor: $e');
    }
  }

  Future<void> updateProfile(int idUsuario, String nombre, String? newPassword, String? avatarUrl) async {
    final url = Uri.parse('$_baseUrl/usuarios/$idUsuario');
    
    try {
      final response = await http.put(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${SessionManager.token}'
        },
        body: jsonEncode({
          'nombre': nombre,
          'password': newPassword,
          'avatarUrl': avatarUrl,
        }),
      );

      if (response.statusCode != 200) {
        throw Exception('Error al actualizar el perfil en el servidor');
      }
    } catch (e) {
      throw Exception('Problema de conexión con el servidor: $e');
    }
  }
}