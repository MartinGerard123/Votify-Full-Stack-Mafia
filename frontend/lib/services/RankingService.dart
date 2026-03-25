import 'dart:convert';
import 'package:frontend/models/RankingDTO.dart';
import 'package:http/http.dart' as http;

class RankingService {
  // Función asíncrona (porque tiene que esperar a que el backend responda)
  Future<List<RankingDto>> obtenerRanking(int idVotacion) async {
    // 1. Apuntamos a la URL de tu Spring Boot
    final url = Uri.parse('http://localhost:8080/api/votaciones/$idVotacion/ranking');
    
    try {
      // 2. Hacemos la llamada GET
      final response = await http.get(url);

      if (response.statusCode == 200) {
        // 3. Si Java responde "OK" (200), decodificamos el JSON
        List<dynamic> jsonList = json.decode(response.body);
        
        // 4. Convertimos la lista de JSON a una lista de RankingDto
        return jsonList.map((json) => RankingDto.fromJson(json)).toList();
      } else {
        throw Exception('Error en el servidor: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('No se pudo conectar con el backend: $e');
    }
  }
}