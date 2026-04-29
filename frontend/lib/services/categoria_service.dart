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

  // OBTENER TODAS LAS CATEGORÍAS
  Future<List<Map<String, dynamic>>> obtenerTodas() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/categorias'),
      headers: _getAuthHeaders(),
    );
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.cast<Map<String, dynamic>>();
    }
    throw Exception('Error al obtener categorías: ${response.statusCode}');
  }

  // CREAR CATEGORÍA CON PREMIOS
  Future<Map<String, dynamic>> crearCategoria({
    required String nombre,
    required String descripcion,
    required String reglas,
    required List<Map<String, dynamic>> premios,
  }) async {
    final body = jsonEncode({
      'nombre': nombre,
      'descripcion': descripcion,
      'reglas': reglas,
      'premios': premios,
    });

    final response = await http.post(
      Uri.parse('$_baseUrl/categorias'),
      headers: _getAuthHeaders(),
      body: body,
    );

    if (response.statusCode == 201) {
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    final mensaje = utf8.decode(response.bodyBytes);
    throw Exception(mensaje);
  }

  // ELIMINAR CATEGORÍA
  Future<void> eliminarCategoria(int id) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/categorias/$id'),
      headers: _getAuthHeaders(),
    );
    if (response.statusCode != 204 && response.statusCode != 200) {
      throw Exception('Error al eliminar la categoría: ${response.statusCode}');
    }
  }

  // VINCULAR VOTACIÓN A CATEGORÍA
  Future<void> vincularVotacion(int idCategoria, int idVotacion) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/categorias/$idCategoria/votaciones/$idVotacion'),
      headers: _getAuthHeaders(),
    );
    if (response.statusCode != 200) {
      throw Exception('Error al vincular votación: ${response.statusCode}');
    }
  }
}