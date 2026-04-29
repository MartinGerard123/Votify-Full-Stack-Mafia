import 'dart:convert';
import 'package:http/http.dart' as http;
import 'session_manager.dart';

class CategoriaService {
  final String _baseUrl = 'http://localhost:8080/api';

  Map<String, String> _getAuthHeaders() {
    final token = SessionManager.token;
    if (token == null) {
      throw Exception('No se encontró token de autenticación. Inicie sesión de nuevo.');
    }
    return {
      'Content-Type': 'application/json; charset=UTF-8',
      'Authorization': 'Bearer $token',
    };
  }

  // Obtener todos los premios de una votación
  Future<List<Map<String, dynamic>>> obtenerPremiosPorVotacion(int idVotacion) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/premios/votacion/$idVotacion'),
      headers: _getAuthHeaders(),
    );
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.cast<Map<String, dynamic>>();
    }
    throw Exception('Error al obtener premios: ${response.statusCode}');
  }

  // Crear un premio para una votación
  Future<Map<String, dynamic>> crearPremioParaVotacion({
    required int idVotacion,
    required String nombre,
    required int orden,
    String cuantia = '',
  }) async {
    final body = jsonEncode({
      'nombre':     nombre,
      'orden':      orden,
      'cuantia':    cuantia,
      'idVotacion': idVotacion,
    });

    final response = await http.post(
      Uri.parse('$_baseUrl/premios'),
      headers: _getAuthHeaders(),
      body: body,
    );

    if (response.statusCode == 201) {
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw Exception(utf8.decode(response.bodyBytes));
  }

  // Eliminar un premio por ID
  Future<void> eliminarPremio(int id) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/premios/$id'),
      headers: _getAuthHeaders(),
    );
    if (response.statusCode != 204 && response.statusCode != 200) {
      throw Exception('Error al eliminar el premio: ${response.statusCode}');
    }
  }
}