import 'dart:convert';
import 'package:http/http.dart' as http;
import '../services/session_manager.dart';

class GanadorManualService {
  static const String _baseUrl = 'http://localhost:8080/api/votaciones';

  // Obtener ganadores manuales de una votacion
  Future<List<Map<String, dynamic>>> obtenerGanadoresManuales(int idVotacion) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/$idVotacion/ganadores-manuales'),
      headers: {'Authorization': 'Bearer ${SessionManager.token}'},
    );
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.cast<Map<String, dynamic>>();
    }
    throw Exception('Error al obtener ganadores manuales');
  }

  // Asignar ganador manual
  Future<Map<String, dynamic>> asignarGanador(
      int idVotacion, int idProyecto, int posicion, String justificacion) async {
    final body = jsonEncode({
      'idProyecto': idProyecto,
      'posicion': posicion,
      'asignadoPor': SessionManager.idUsuario,
      'justificacion': justificacion,
    });

    final response = await http.post(
      Uri.parse('$_baseUrl/$idVotacion/ganadores-manuales'),
      headers: {
        'Authorization': 'Bearer ${SessionManager.token}',
        'Content-Type': 'application/json',
      },
      body: body,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Error al asignar ganador manual');
  }

  // Eliminar un ganador manual por ID
  Future<void> eliminarGanador(int idGanador) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/ganadores-manuales/$idGanador'),
      headers: {'Authorization': 'Bearer ${SessionManager.token}'},
    );
    if (response.statusCode != 200) {
      throw Exception('Error al eliminar ganador manual');
    }
  }

  // Revertir a ranking automatico
  Future<void> revertirAAutomatico(int idVotacion) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/$idVotacion/ganadores-manuales'),
      headers: {'Authorization': 'Bearer ${SessionManager.token}'},
    );
    if (response.statusCode != 200) {
      throw Exception('Error al revertir ranking');
    }
  }

  // Verificar si tiene ganadores manuales
  Future<bool> tieneGanadoresManuales(int idVotacion) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/$idVotacion/tiene-ganadores-manuales'),
      headers: {'Authorization': 'Bearer ${SessionManager.token}'},
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['tieneGanadoresManuales'] ?? false;
    }
    return false;
  }
}