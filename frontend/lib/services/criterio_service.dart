import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/criterio_dto.dart';
import '../models/votacion_criterio_dto.dart';

class CriterioService {
  static const String _baseUrl = 'http://localhost:8080/api';

  Future<List<CriterioDTO>> obtenerCriteriosPredefinidos() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/criterios'));
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((e) => CriterioDTO.fromJson(e as Map<String, dynamic>)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<List<VotacionCriterioDTO>> obtenerCriteriosDeVotacion(int idVotacion) async {
    final response = await http.get(Uri.parse('$_baseUrl/votaciones/$idVotacion/criterios'));
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => VotacionCriterioDTO.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Error al cargar criterios de la votación');
  }
}
