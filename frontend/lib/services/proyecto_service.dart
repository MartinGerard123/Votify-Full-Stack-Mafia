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

  Future<List<int>> obtenerProyectosVotadosPorUsuario(int idUsuario, int idVotacion) async {
  final String url = 'http://localhost:8080/api/votaciones/$idVotacion/proyectos-votados/usuario/$idUsuario';
  
  final response = await http.get(Uri.parse(url));
  
  if (response.statusCode == 200) {
    List<dynamic> data = jsonDecode(response.body);
    return data.cast<int>();
  } else {
    return [];
  }
}
}