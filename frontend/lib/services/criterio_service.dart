import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/criterio_dto.dart';
import '../models/votacion_criterio_dto.dart';
import 'session_manager.dart';

class CriterioService {
  static const String _baseUrl = 'http://localhost:8080/api';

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

  Future<List<CriterioDTO>> obtenerCriteriosPredefinidos() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/criterios'), headers: _getAuthHeaders());
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
        return data.map((e) => CriterioDTO.fromJson(e as Map<String, dynamic>)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<List<VotacionCriterioDTO>> obtenerCriteriosDeVotacion(int idVotacion) async {
    final response = await http.get(Uri.parse('$_baseUrl/votaciones/$idVotacion/criterios'), headers: _getAuthHeaders());
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((e) => VotacionCriterioDTO.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Error al cargar criterios de la votación');
  }
}
