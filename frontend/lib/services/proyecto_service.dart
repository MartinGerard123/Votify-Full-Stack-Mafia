import 'dart:convert';
import 'package:http/http.dart' as http;

class ProyectoService {
  static const String baseUrl = 'http://localhost:8080/api/proyectos';

  Future<List<dynamic>> obtenerProyectosPorEvento(int idEvento) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/evento/$idEvento'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Error al cargar proyectos: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }
}