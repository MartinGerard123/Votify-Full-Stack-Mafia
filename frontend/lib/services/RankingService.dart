import 'dart:convert';
import 'package:frontend/models/EventoDto.dart';
import 'package:frontend/models/VotacionDto.dart';
import 'package:http/http.dart' as http;


import 'package:frontend/models/RankingDto.dart';

class RankingService {
  final String baseUrl = 'http://127.0.0.1:8080/api';

  // Obtener el ranking (lo que ya tenías)
  Future<List<RankingDto>> obtenerRanking(int idVotacion) async {
    final url = Uri.parse('$baseUrl/votaciones/$idVotacion/ranking');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        List<dynamic> jsonList = json.decode(response.body);
        return jsonList.map((json) => RankingDto.fromJson(json)).toList();
      } else {
        throw Exception('Error en el servidor: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('No se pudo conectar con el backend: $e');
    }
  }

Future<List<EventoDto>> obtenerEventos() async {
  final url = Uri.parse('$baseUrl/eventos');
  try {
    final response = await http.get(url);
    
    // 🔥 ESTO ES LO QUE NECESITAMOS VER:
    print("--- JSON RECIBIDO DESDE JAVA ---");
    print(response.body); 
    print("--------------------------------");

    if (response.statusCode == 200) {
      List<dynamic> jsonList = json.decode(response.body);
      return jsonList.map((json) => EventoDto.fromJson(json)).toList();
    } else {
      throw Exception('Error al cargar eventos');
    }
  } catch (e) {
    throw Exception('Error de conexión: $e');
  }
}
  // NUEVO: Obtener votaciones de un evento
  Future<List<VotacionDto>> obtenerVotacionesPorEvento(int idEvento) async {
    final url = Uri.parse('$baseUrl/votaciones/evento/$idEvento');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        List<dynamic> jsonList = json.decode(response.body);
        return jsonList.map((json) => VotacionDto.fromJson(json)).toList();
      } else {
        throw Exception('Error al cargar votaciones');
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }
}