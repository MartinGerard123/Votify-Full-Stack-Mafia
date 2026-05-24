import 'dart:convert';
import 'package:frontend/models/EventoDTO.dart';
import 'package:frontend/models/VotacionDTO.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/models/RankingDTO.dart';
import 'package:frontend/models/ProgresoVotacionDTO.dart';
import 'session_manager.dart';

class RankingService {
  final String baseUrl = 'http://127.0.0.1:8080/api';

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

  Future<List<RankingDTO>> obtenerRanking(int idVotacion, String? tipoRanking) async {
    final path = tipoRanking != null
        ? '$baseUrl/votaciones/$idVotacion/ranking?filtro=$tipoRanking'
        : '$baseUrl/votaciones/$idVotacion/ranking';
    final url = Uri.parse(path);

    try {
      final response = await http.get(url, headers: _getAuthHeaders());

      if (response.statusCode == 200) {
        List<dynamic> jsonList = json.decode(utf8.decode(response.bodyBytes));
        return jsonList.map((json) => RankingDTO.fromJson(json)).toList();
      } else {
        throw Exception('Error en el servidor: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('No se pudo conectar con el backend: $e');
    }
  }

  Future<ProgresoVotacionDTO> obtenerProgresoVotacion(int idVotacion) async {
    final url = Uri.parse('$baseUrl/votaciones/$idVotacion/progreso');
    try {
      final response = await http.get(url, headers: _getAuthHeaders());
      if (response.statusCode == 200) {
        return ProgresoVotacionDTO.fromJson(json.decode(utf8.decode(response.bodyBytes)));
      } else {
        throw Exception('Error al cargar progreso: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  Future<List<EventoDTO>> obtenerEventos() async {
    final url = Uri.parse('$baseUrl/eventos');
    try {
      final response = await http.get(url, headers: _getAuthHeaders());
      if (response.statusCode == 200) {
        List<dynamic> jsonList = json.decode(utf8.decode(response.bodyBytes));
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
      final response = await http.get(url, headers: _getAuthHeaders());
      if (response.statusCode == 200) {
        List<dynamic> jsonList = json.decode(utf8.decode(response.bodyBytes));
        return jsonList.map((json) => VotacionDTO.fromJson(json)).toList();
      } else {
        print('Error en el servidor (${response.statusCode}) al cargar votaciones para evento $idEvento');
        return []; // Retorna lista vacía en vez de lanzar excepción
      }
    } catch (e) {
      print('Error de conexión al cargar votaciones: $e');
      return []; // Retorna lista vacía en vez de lanzar excepción
    }
  }
}