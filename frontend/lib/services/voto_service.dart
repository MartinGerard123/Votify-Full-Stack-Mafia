import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/voto_dto.dart';
import '../models/voto_bulk_dto.dart';
import 'session_manager.dart';

class VotoService {
  static const String baseUrl = 'http://localhost:8080/api';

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

  Future<List<dynamic>> obtenerSesionesVotacion(int idEvento) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/votaciones/evento/$idEvento'), headers: _getAuthHeaders());
      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      } else {
        throw Exception('Error al cargar sesiones: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<double> obtenerPuntosGastados(int idVotacion, int idUsuario) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/votaciones/$idVotacion/puntos-gastados/usuario/$idUsuario'), headers: _getAuthHeaders());
      if (response.statusCode == 200) {
        return double.tryParse(response.body) ?? 0.0;
      }
      return 0.0;
    } catch (e) {
      return 0.0;
    }
  }

  Future<void> enviarVoto(VotoRequestDTO voto) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/votos'),
        headers: _getAuthHeaders(),
        body: jsonEncode(voto.toJson()),
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        // Extrae el mensaje de error provisto por el servidor.
        throw Exception(response.body);
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> enviarVotacionBulk(VotoBulkDTO votoBulk) async {
    try {
      final bodyJson = jsonEncode(votoBulk.toJson());

      final response = await http.post(
        Uri.parse('$baseUrl/votos/bulk'),
        headers: _getAuthHeaders(),
        body: bodyJson,
      );


      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception(response.body);
      }
    } catch (e) {
      rethrow;
    }
  }

  // Envía las notas por criterio; el backend calcula y guarda el promedio ponderado
  Future<void> enviarVotoMulticriterio({
    required int idUsuario,
    required int idVotacion,
    required int idProyecto,
    String? comentario,
    required List<Map<String, dynamic>> notas,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/votos/multicriterio'),
        headers: _getAuthHeaders(),
        body: jsonEncode({
          'idUsuario': idUsuario,
          'idVotacion': idVotacion,
          'idProyecto': idProyecto,
          'comentario': comentario,
          'notas': notas,
        }),
      );
      if (response.statusCode != 200 && response.statusCode != 201) {
        final data = jsonDecode(response.body);
        throw Exception(data['error'] ?? 'Error al enviar voto multicriterio');
      }
    } catch (e) {
      rethrow;
    }
  }

  

}