import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:frontend/models/EventoDTO.dart';
import 'package:frontend/models/ParticipanteDTO.dart';

class EventoService {
  static const String baseUrl = 'http://localhost:8080/api/eventos';

  /// Obtener todos los eventos
  Future<List<EventoDTO>> obtenerTodos() async {
    try {
      final response = await http.get(Uri.parse(baseUrl));

      if (response.statusCode == 200) {
        final List<dynamic> jsonData = jsonDecode(response.body);
        return jsonData
            .map((json) => EventoDTO.fromJson(json as Map<String, dynamic>))
            .toList();
      } else {
        throw Exception('Error al obtener eventos: ${response.statusCode}');
      }
    } catch (e) {
      print('Error en obtenerTodos: $e');
      rethrow;
    }
  }

  /// Crear un nuevo evento
  Future<EventoDTO> crearEvento(String nombre, String? descripcion, DateTime? inicio, DateTime? fin) async {
    try {
      final response = await http.post(
        Uri.parse(baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nombre': nombre,
          'descripcion': descripcion ?? '',
          'estado': 'CREADO',
          'fechaInicioVotacion': inicio?.toIso8601String(),
          'fechaFinVotacion': fin?.toIso8601String(),
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        return EventoDTO.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      } else {
        throw Exception('Error al crear evento: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Editar un evento existente
  Future<EventoDTO> editarEvento(
    int idEvento,
    String nombre,
    String? descripcion,
    String? estado,
    DateTime? inicio, // Nuevo parámetro
    DateTime? fin,    // Nuevo parámetro
  ) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/$idEvento'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nombre': nombre,
          'descripcion': descripcion,
          'estado': estado,
          // Convertimos las fechas a formato ISO para que Java las entienda
          'fechaInicioVotacion': inicio?.toIso8601String(),
          'fechaFinVotacion': fin?.toIso8601String(),
        }),
      );

      if (response.statusCode == 200) {
        return EventoDTO.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      } else {
        throw Exception('Error al editar: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Eliminar un evento
  Future<void> eliminarEvento(int idEvento) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/$idEvento'),
      );

      if (response.statusCode != 204 && response.statusCode != 200) {
        throw Exception('Error al eliminar evento: ${response.statusCode}');
      }
    } catch (e) {
      print('Error en eliminarEvento: $e');
      rethrow;
    }
  }

  /// Asignar un participante a un evento
  Future<ParticipanteDTO> asignarParticipante(int idEvento, String email, String rol) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/$idEvento/participantes'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'rol': rol}),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        return ParticipanteDTO.fromJson(jsonDecode(response.body));
      } else {
        // En lugar de inventar un mensaje, mostramos lo que dice el servidor
        final serverMessage = response.body.isNotEmpty ? response.body : 'Error desconocido';
        throw Exception(serverMessage);
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Obtener todos los participantes de un evento
  Future<List<ParticipanteDTO>> obtenerParticipantes(int idEvento) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/$idEvento/participantes'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> jsonData = jsonDecode(response.body);
        return jsonData
            .map((json) => ParticipanteDTO.fromJson(json))
            .toList();
      } else {
        throw Exception('Error al obtener participantes: ${response.statusCode}');
      }
    } catch (e) {
      print('Error en obtenerParticipantes: $e');
      rethrow;
    }
  }

  /// Actualizar rol de un participante
  Future<void> actualizarRolParticipante(int idParticipante, String nuevoRol) async {
    try {
      final response = await http.put(
        // El controlador Java espera @RequestParam Rol nuevoRol, por lo que 
        // el nombre en la URL debe ser "nuevoRol" y el valor en MAYÚSCULAS.
        Uri.parse('$baseUrl/participantes/$idParticipante?nuevoRol=${nuevoRol.toUpperCase()}'),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return; // Éxito. No necesitamos procesar el body de respuesta
      } else {
        throw Exception(response.body.isNotEmpty ? response.body : 'Error HTTP ${response.statusCode}');
      }
    } catch (e) {
      print('Error en actualizarRolParticipante: $e');
      rethrow;
    }
  }

  /// Eliminar un participante del evento
  Future<void> eliminarParticipante(int idParticipante) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/participantes/$idParticipante'),
      );

      if (response.statusCode != 204 && response.statusCode != 200) {
        throw Exception('Error al eliminar participante: ${response.statusCode}');
      }
    } catch (e) {
      print('Error en eliminarParticipante: $e');
      rethrow;
    }
  }
}