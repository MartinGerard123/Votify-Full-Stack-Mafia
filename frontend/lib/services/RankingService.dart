import 'dart:convert';
import 'package:frontend/models/EventoDTO.dart';
import 'package:frontend/models/VotacionDTO.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/models/RankingDTO.dart';

class RankingService {
  final String baseUrl = 'http://127.0.0.1:8080/api';

  // 🔥 CAMBIO: Ahora recibe el tipo de ranking (POPULAR o EXPERTA)
  Future<List<RankingDTO>> obtenerRanking(int idVotacion, String tipoRanking) async {
    // Lo enviamos como parámetro de consulta (Query Parameter)
    final url = Uri.parse('$baseUrl/votaciones/$idVotacion/ranking?filtro=$tipoRanking');
    
    try {
      print('🟢 PIDIENDO RANKING A: $url');
      final response = await http.get(url);
      print('🔵 RESPUESTA RANKING (${response.statusCode}): ${response.body}');
      
      if (response.statusCode == 200) {
        List<dynamic> jsonList = json.decode(response.body);
        return jsonList.map((json) => RankingDTO.fromJson(json)).toList();
      } else {
        throw Exception('Error en el servidor: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('No se pudo conectar con el backend: $e');
    }
  }

  Future<List<EventoDTO>> obtenerEventos() async {
    final url = Uri.parse('$baseUrl/eventos');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        List<dynamic> jsonList = json.decode(response.body);
        return jsonList.map((json) => EventoDTO.fromJson(json)).toList();
      } else {
        throw Exception('Error al cargar eventos');
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  Future<List<VotacionDTO>> obtenerVotacionesPorEvento(int idEvento) async {
    final url = Uri.parse('$baseUrl/votaciones/evento/$idEvento');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        List<dynamic> jsonList = json.decode(response.body);
        return jsonList.map((json) => VotacionDTO.fromJson(json)).toList();
      } else {
        throw Exception('Error al cargar votaciones');
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }
}