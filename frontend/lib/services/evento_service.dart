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
          'fechaInicioVotacion': inicio?.toIso8601String(), // Enviamos como texto ISO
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
        body: jsonEncode({
          'email': email,
          'rol': rol,
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        return ParticipanteDTO.fromJson(jsonDecode(response.body));
      } else {
        final body = response.body?.trim();
        final message = body != null && body.isNotEmpty
            ? 'Error al asignar participante: ${response.statusCode} - $body'
            : 'Error al asignar participante: ${response.statusCode}';

        if (response.statusCode == 404) {
          throw Exception('Usuario no encontrado con ese email. $message');
        } else if (response.statusCode == 409) {
          throw Exception('El usuario ya está asignado a este evento. $message');
        } else {
          throw Exception(message);
        }
      }
    } catch (e) {
      print('Error en asignarParticipante: $e');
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
  Future<ParticipanteDTO> actualizarRolParticipante(int idParticipante, String nuevoRol) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/participantes/$idParticipante'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'rol': nuevoRol,
        }),
      );

      if (response.statusCode == 200) {
        return ParticipanteDTO.fromJson(jsonDecode(response.body));
      } else {
        throw Exception('Error al actualizar rol: ${response.statusCode}');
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