import 'dart:convert';
import 'package:http/http.dart' as http;
import 'session_manager.dart';

class AuthService {
  // Usa localhost si pruebas en la Web. 
  // Usa 10.0.2.2 si pruebas en un Emulador de Android.
  // Usa la IP de tu PC (ej: 192.168.1.X) si pruebas en un dispositivo físico.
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
        // Imprime el error que devuelve Spring Boot
        print('Error del servidor: ${response.statusCode} - ${response.body}');
        throw Exception('Credenciales incorrectas o error en el servidor');
      }
    } catch (e) {
      // Imprime el error si Flutter ni siquiera puede llegar a Spring Boot
      print('Error de conexión grave: $e');
      // Lanza el error para que la pantalla de login lo vea
      throw Exception('Fallo de red: $e');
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
        print('Error del servidor: ${response.statusCode} - ${response.body}');
        throw Exception('El correo ya está en uso o hubo un error en el servidor');
      }
    } catch (e) {
      throw Exception('Fallo de red: $e');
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
          'password': newPassword, // Puede ser nulo si no quiere cambiarla
          'avatarUrl': avatarUrl,
        }),
      );

      if (response.statusCode != 200) {
        throw Exception('Error al actualizar el perfil');
      }
    } catch (e) {
      throw Exception('Fallo de red: $e');
    }
  }
}