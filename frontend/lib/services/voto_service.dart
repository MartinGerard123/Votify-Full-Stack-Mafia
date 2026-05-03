import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/voto_dto.dart';
import '../models/voto_bulk_dto.dart';

class VotoService {
  static const String baseUrl = 'http://localhost:8080/api';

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

  Future<void> enviarVoto(VotoRequestDTO voto) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/votos'),
        headers: {'Content-Type': 'application/json'},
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
        headers: {'Content-Type': 'application/json'},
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
        headers: {'Content-Type': 'application/json'},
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