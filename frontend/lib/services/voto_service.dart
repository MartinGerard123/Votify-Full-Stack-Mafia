import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/voto_dto.dart';
import '../models/voto_bulk_dto.dart';

class VotoService {
  static const String baseUrl = 'http://localhost:8080/api';

  // Obtener sesiones de votación activas para un evento
  Future<List<dynamic>> obtenerSesionesVotacion(int idEvento) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/votaciones/evento/$idEvento'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Error al cargar sesiones: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  // Obtener puntos ya gastados en una categoría de reparto
  Future<double> obtenerPuntosGastados(int idVotacion, int idUsuario) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/votaciones/$idVotacion/puntos-gastados/usuario/$idUsuario'));
      if (response.statusCode == 200) {
        return double.tryParse(response.body) ?? 0.0;
      }
      return 0.0;
    } catch (e) {
      return 0.0;
    }
  }

  // Enviar la evaluación del jurado al Backend
  Future<void> enviarVoto(VotoRequestDTO voto) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/votos'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(voto.toJson()),
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        // Capturamos el error que lanza el Backend (ej: "Ya has votado")
        throw Exception(response.body);
      }
    } catch (e) {
      rethrow;
    }
  }

  // Enviar múltiples votos al Backend (Mecánica Dinámica)
  Future<void> enviarVotacionBulk(VotoBulkDTO votoBulk) async {
    try {
      final bodyJson = jsonEncode(votoBulk.toJson());

      final response = await http.post(
        Uri.parse('$baseUrl/votos/bulk'),
        headers: {'Content-Type': 'application/json'},
        body: bodyJson,
      );
      

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception(response.body); // Atrapamos el error que envíe el Backend
      }
    } catch (e) {
      rethrow;
    }
  }
}