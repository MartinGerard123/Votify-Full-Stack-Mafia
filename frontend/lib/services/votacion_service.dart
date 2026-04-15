import 'dart:convert';
import 'package:http/http.dart' as http;

class VotacionService {
 
  final String baseUrl = 'http://localhost:8080/api/votaciones';

  // 1. Obtener votaciones de un evento
  Future<List<dynamic>> obtenerVotacionesPorEvento(int idEvento) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/evento/$idEvento'));
      if (response.statusCode == 200) {
        if (response.body.isEmpty) return [];
        final data = jsonDecode(response.body);
        return data is List ? data : [];
      }
      // Si el backend da error (404, 500...), en lugar de lanzar una excepción,
      // devolvemos una lista vacía. Así la app nunca colapsa.
      print('Advertencia: El servidor devolvió código ${response.statusCode} al pedir votaciones.');
      return [];
    } catch (e) {
      // Si hay error de CORS o el servidor está apagado, tampoco colapsamos.
      print('Error de conexión al cargar votaciones: $e');
      return [];
    }
  }

  // 2. Crear una nueva votación (con los permisos de Popular y Experta)
  Future<void> crearVotacion(int idEvento, String nombre, bool popular, bool experta, String tipoMecanica, int? puntosMaximos) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'idEvento': idEvento,
        'nombre': nombre,
        'votacionPopular': popular,
        'votacionExperta': experta,
        'tipoMecanica': tipoMecanica,
        'puntosMaximos': puntosMaximos,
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