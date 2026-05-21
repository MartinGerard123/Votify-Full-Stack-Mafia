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
      final response = await http.get(Uri.parse('$baseUrl/evento/$idEvento'), headers: _getAuthHeaders());
      if (response.statusCode == 200) {
        if (response.body.isEmpty) return [];
        final decodedBody = utf8.decode(response.bodyBytes).trim();
        if (decodedBody.isEmpty) return [];
        final data = jsonDecode(decodedBody);
        return data is List ? data : [];
      }
      print('Advertencia: El servidor devolvió código ${response.statusCode} al pedir votaciones.');
      return [];
    } catch (e) {
      print('Error de conexión al cargar votaciones: $e');
      return [];
    }
  }

  // Devuelve el ID de la votación creada para poder enlazarle criterios si es MULTICRITERIO
  Future<int> crearVotacion(int idEvento, String nombre, DateTime fechaInicio, DateTime fechaFin, bool popular, bool experta, String tipoMecanica, int? puntosMaximos, {bool permiteAutovoto = true, bool esAnonima = false, bool comentariosObligatorios = false}) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: _getAuthHeaders(),
      body: jsonEncode({
        'idEvento': idEvento,
        'nombre': nombre,
        'inicio': fechaInicio.toIso8601String(),
        'fin': fechaFin.toIso8601String(),
        'votacionPopular': popular,
        'votacionExperta': experta,
        'tipoMecanica': tipoMecanica,
        'puntosMaximos': puntosMaximos,
        'permiteAutovoto': permiteAutovoto,
        'esAnonima': esAnonima,
        'comentariosObligatorios': comentariosObligatorios,
      }),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Error al crear votación: ${response.statusCode}');
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    return data['id'] as int;
  }

  Future<void> eliminarVotacion(int idVotacion) async {
    final response = await http.delete(Uri.parse('$baseUrl/$idVotacion'), headers: _getAuthHeaders());
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Error al eliminar votación');
    }
  }

  // UT-2: Actualizar el permiso de autovoto de una votación
  Future<void> actualizarAutovoto(int idVotacion, bool permite) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/$idVotacion/autovoto?permite=$permite'),
      headers: _getAuthHeaders(),
    );
    if (response.statusCode != 200) {
      throw Exception('Error al actualizar autovoto: ${response.statusCode}');
    }
  }

  // UT-2: Obtener una votación por ID (para leer permiteAutovoto)
  Future<Map<String, dynamic>?> obtenerPorId(int idVotacion) async {
    final response = await http.get(Uri.parse('$baseUrl/$idVotacion'), headers: _getAuthHeaders());
    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    }
    return null;
  }

  Future<void> asignarCriterios(int idVotacion, List<Map<String, dynamic>> criterios) async {
    final response = await http.post(
      Uri.parse('$baseUrl/$idVotacion/criterios'),
      headers: _getAuthHeaders(),
      body: jsonEncode(criterios),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Error al asignar criterios: ${response.statusCode}');
    }
  }

Future<void> editarVotacion(int idVotacion, int idEvento, String nombre, DateTime? fechaInicio, DateTime? fechaFin, bool popular, bool experta, String tipoMecanica, int? puntosMaximos, {bool permiteAutovoto = true, bool esAnonima = false, bool comentariosObligatorios = false}) async {
    final url = Uri.parse('$baseUrl/$idVotacion');
    final response = await http.put(url, headers: _getAuthHeaders(), body: jsonEncode({
      'idEvento': idEvento,
      'nombre': nombre,
      'inicio': fechaInicio?.toIso8601String(),
      'fin': fechaFin?.toIso8601String(),
      'votacionPopular': popular,
      'votacionExperta': experta,
      'tipoMecanica': tipoMecanica,
      'puntosMaximos': puntosMaximos,
      'permiteAutovoto': permiteAutovoto,
      'esAnonima': esAnonima,
      'comentariosObligatorios': comentariosObligatorios,
    }));
    if (response.statusCode != 200) throw Exception('Error al editar votación: ${response.statusCode} - ${response.body}');
  }

  Future<void> actualizarAnonima(int idVotacion, bool valor) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/$idVotacion/anonima?valor=$valor'),
      headers: _getAuthHeaders(),
    );
    if (response.statusCode != 200) throw Exception('Error al actualizar anonimato: ${response.statusCode}');
  }

  Future<void> actualizarComentariosObligatorios(int idVotacion, bool valor) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/$idVotacion/comentarios-obligatorios?valor=$valor'),
      headers: _getAuthHeaders(),
    );
    if (response.statusCode != 200) throw Exception('Error al actualizar comentarios obligatorios: ${response.statusCode}');
  }

  Future<void> pausarVotacion(int idVotacion) async {
    final response = await http.patch(Uri.parse('$baseUrl/$idVotacion/pausar'), headers: _getAuthHeaders());
    if (response.statusCode != 200) {
      throw Exception('Error al pausar votación: ${response.statusCode} - ${response.body}');
    }
  }

  Future<void> reanudarVotacion(int idVotacion) async {
    final response = await http.patch(Uri.parse('$baseUrl/$idVotacion/reanudar'), headers: _getAuthHeaders());
    if (response.statusCode != 200) {
      throw Exception('Error al reanudar votación: ${response.statusCode} - ${response.body}');
    }
  }

  Future<void> finalizarVotacion(int idVotacion) async {
    final response = await http.patch(Uri.parse('$baseUrl/$idVotacion/finalizar'), headers: _getAuthHeaders());
    if (response.statusCode != 200) {
      throw Exception('Error al finalizar votación: ${response.statusCode} - ${response.body}');
    }
  }

}
