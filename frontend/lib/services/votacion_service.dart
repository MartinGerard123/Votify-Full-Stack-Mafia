import 'dart:convert';
import 'package:http/http.dart' as http;
import 'session_manager.dart';

class VotacionService {

  final String baseUrl = 'http://localhost:8080/api/votaciones';

Map<String, String> _getAuthHeaders() {
    final token = SessionManager.token;

    if (token == null) {
      // Si no hay token, no podemos hacer peticiones seguras.
      // Lanzamos una excepción para detener el flujo.
      throw Exception('No se encontró token de autenticación. Inicie sesión de nuevo.');
    }

    return {
      'Content-Type': 'application/json; charset=UTF-8',
      'Authorization': 'Bearer $token',
    };
  }

  Future<List<dynamic>> obtenerVotacionesPorEvento(int idEvento) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/evento/$idEvento'));
      if (response.statusCode == 200) {
        if (response.body.isEmpty) return [];
        final data = jsonDecode(response.body);
        return data is List ? data : [];
      }
      // Evita bloqueos en la interfaz retornando vacío tras un error.
      print('Advertencia: El servidor devolvió código ${response.statusCode} al pedir votaciones.');
      return [];
    } catch (e) {
      print('Error de conexión al cargar votaciones: $e');
      return [];
    }
  }

String calcularEstadoVotacion(DateTime? inicio, DateTime? fin) {
    final ahora = DateTime.now();
    if (inicio != null && ahora.isBefore(inicio)) return 'PROGRAMADA';
    if (fin != null && ahora.isAfter(fin)) return 'FINALIZADA';
    return 'ACTIVA';
  }
  // Devuelve el ID de la votación creada para poder enlazarle criterios si es MULTICRITERIO
  Future<int> crearVotacion(int idEvento, String nombre, DateTime fechaInicio, DateTime fechaFin, bool popular, bool experta, String tipoMecanica, int? puntosMaximos) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'idEvento': idEvento,
        'nombre': nombre,
        'inicio': fechaInicio.toIso8601String(),
        'fin': fechaFin.toIso8601String(),
        'estado': calcularEstadoVotacion(fechaInicio, fechaFin),
        'votacionPopular': popular,
        'votacionExperta': experta,
        'tipoMecanica': tipoMecanica,
        'puntosMaximos': puntosMaximos,
      }),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Error al crear votación');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return data['id'] as int;
  }

  Future<void> eliminarVotacion(int idVotacion) async {
    final response = await http.delete(Uri.parse('$baseUrl/$idVotacion'));
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Error al eliminar votación');
    }
  }

  // Asigna (o reemplaza) los criterios de una votación MULTICRITERIO
  Future<void> asignarCriterios(int idVotacion, List<Map<String, dynamic>> criterios) async {
    final response = await http.post(
      Uri.parse('$baseUrl/$idVotacion/criterios'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(criterios),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Error al asignar criterios a la votación');
    }
  }

Future<void> editarVotacion(int idVotacion, int idEvento, String nombre, DateTime? fechaInicio, DateTime? fechaFin, bool popular, bool experta, String tipoMecanica, int? puntosMaximos) async {
    final url = Uri.parse('$baseUrl/$idVotacion');
    final response = await http.put(url, headers: _getAuthHeaders(), body: jsonEncode({
      'idEvento': idEvento,
      'nombre': nombre,
      'inicio': fechaInicio?.toIso8601String(),
      'fin': fechaFin?.toIso8601String(),
      'estado': calcularEstadoVotacion(fechaInicio, fechaFin),
      'votacionPopular': popular,
      'votacionExperta': experta,
      'tipoMecanica': tipoMecanica,
      'puntosMaximos': puntosMaximos,
    }));
    if (response.statusCode != 200) throw Exception('Error al editar votación');
  }

}
