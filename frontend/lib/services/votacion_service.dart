import 'dart:convert';
import 'package:http/http.dart' as http;

class VotacionService {
 
  final String baseUrl = 'http://127.0.0.1:8080/api/votaciones';

  // 1. Obtener votaciones de un evento
  Future<List<dynamic>> obtenerVotacionesPorEvento(int idEvento) async {
    final response = await http.get(Uri.parse('$baseUrl/evento/$idEvento'));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Error al cargar votaciones');
  }

  // 2. Crear una nueva votación (con los permisos de Popular y Experta)
  Future<void> crearVotacion(int idEvento, String nombre, bool popular, bool experta) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'idEvento': idEvento,
        'nombre': nombre, // O 'tipo', según cómo se llame en tu Java VotacionDTO
        'votacionPopular': popular,
        'votacionExperta': experta,
      }),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Error al crear votación');
    }
  }

  // 3. Eliminar una votación
  Future<void> eliminarVotacion(int idVotacion) async {
    final response = await http.delete(Uri.parse('$baseUrl/$idVotacion'));
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Error al eliminar votación');
    }
  }
}