import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/EventoDTO.dart';
import '../models/ParticipanteDTO.dart';
import 'session_manager.dart';

class EventoService {
  // La misma URL base que usamos en AuthService
  final String _baseUrl = 'http://localhost:8080/api';

  /// **MÉTODO CLAVE**
  /// Crea las cabeceras HTTP necesarias para las peticiones autenticadas.
  /// Incluye el token JWT que guardamos en el SessionManager.
  Map<String, String> _getAuthHeaders() {
    final token = SessionManager.token;

    if (token == null) {
      // Si no hay token, no podemos hacer peticiones seguras.
      // Lanzamos una excepción para detener el flujo.
      throw Exception('No se encontró token de autenticación. Inicie sesión de nuevo.');
    }

    return {
      'Content-Type': 'application/json; charset=UTF-8',
      'Authorization': 'Bearer $token',
    };
  }

  Future<List<EventoDTO>> obtenerTodos() async {
    final idUsuario = SessionManager.idUsuario;
    // Si tenemos el ID del usuario en sesión, lo adjuntamos para que el backend nos devuelva su rol específico
    final String urlString = idUsuario != null 
        ? '$_baseUrl/eventos?idUsuario=$idUsuario' 
        : '$_baseUrl/eventos';
    final url = Uri.parse(urlString);
    final headers = _getAuthHeaders();

    final response = await http.get(url, headers: headers);

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((json) => EventoDTO.fromJson(json)).toList();
    } else {
      // Aquí podrías manejar errores específicos como 401 (No autorizado)
      throw Exception('Error al obtener los eventos: ${response.statusCode}');
    }
  }

  Future<void> eliminarEvento(int id) async {
    final url = Uri.parse('$_baseUrl/eventos/$id');
    final headers = _getAuthHeaders();

    final response = await http.delete(url, headers: headers);

    if (response.statusCode != 204 && response.statusCode != 200) {
      throw Exception('Error al eliminar el evento: ${response.statusCode}');
    }
  }

  Future<EventoDTO?> crearEvento(String nombre, String descripcion, DateTime? fechaInicio, DateTime? fechaFin) async {
    final url = Uri.parse('$_baseUrl/eventos');
    final response = await http.post(url, headers: _getAuthHeaders(), body: jsonEncode({
      'nombre': nombre,
      'descripcion': descripcion,
      'fechaInicioVotacion': fechaInicio?.toIso8601String(),
      'fechaFinVotacion': fechaFin?.toIso8601String(),
    }));
    if (response.statusCode == 200 || response.statusCode == 201) {
      return EventoDTO.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
    }
    throw Exception('Error al crear evento');
  }

  Future<void> editarEvento(int id, String nombre, String descripcion, String? estado, DateTime? fechaInicio, DateTime? fechaFin) async {
    final url = Uri.parse('$_baseUrl/eventos/$id');
    final response = await http.put(url, headers: _getAuthHeaders(), body: jsonEncode({
      'nombre': nombre,
      'descripcion': descripcion,
      'estado': estado,
      'fechaInicioVotacion': fechaInicio?.toIso8601String(),
      'fechaFinVotacion': fechaFin?.toIso8601String(),
    }));
    if (response.statusCode != 200) throw Exception('Error al editar evento');
  }

  Future<List<ParticipanteDTO>> obtenerParticipantes(int idEvento) async {
    final url = Uri.parse('$_baseUrl/eventos/$idEvento/participantes');
    final response = await http.get(url, headers: _getAuthHeaders());
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((json) => ParticipanteDTO.fromJson(json)).toList();
    }
    throw Exception('Error al obtener participantes');
  }

  Future<void> actualizarRolParticipante(int idParticipante, String nuevoRol) async {
    final url = Uri.parse('$_baseUrl/participantes/$idParticipante/rol');
    final response = await http.put(url, headers: _getAuthHeaders(), body: jsonEncode({'rol': nuevoRol}));
    if (response.statusCode != 200) throw Exception('Error al actualizar rol');
  }

  Future<void> eliminarParticipante(int idParticipante) async {
    final url = Uri.parse('$_baseUrl/participantes/$idParticipante');
    final response = await http.delete(url, headers: _getAuthHeaders());
    if (response.statusCode != 200 && response.statusCode != 204) throw Exception('Error al eliminar participante');
  }

  Future<void> asignarParticipante(int idEvento, String email, String rol) async {
    // Ajusta la URL al endpoint que vayas a crear en tu backend (ej: /api/participantes/asignar)
    final url = Uri.parse('$_baseUrl/participantes/asignar');
    final response = await http.post(url, headers: _getAuthHeaders(), body: jsonEncode({
      'idEvento': idEvento,
      'email': email,
      // Convertimos el rol a mayúsculas para coincidir con los valores esperados por tu Backend ('JURADO', etc.)
      'rol': rol.toUpperCase(), 
    }));
    if (response.statusCode != 200 && response.statusCode != 201) throw Exception('Error al asignar participante');
  }
}