import 'dart:convert';
import 'package:http/http.dart' as http;
import 'session_manager.dart';

class ProyectoService {
  static const String baseUrl = 'http://localhost:8080/api/proyectos';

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

  Future<List<dynamic>> obtenerProyectosPorEvento(int idEvento) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/evento/$idEvento'), headers: _getAuthHeaders());
      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      } else {
        throw Exception('Error al cargar proyectos: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<List<int>> obtenerProyectosVotadosPorUsuario(int idUsuario, int idVotacion) async {
    final String url = 'http://localhost:8080/api/votaciones/$idVotacion/proyectos-votados/usuario/$idUsuario';
    
    final response = await http.get(Uri.parse(url), headers: _getAuthHeaders());
    
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.cast<int>();
    } else {
      return [];
    }
  }
}