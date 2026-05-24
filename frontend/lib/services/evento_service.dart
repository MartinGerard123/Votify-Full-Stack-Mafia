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
    print("=== DEBUG FRONTEND: Solicitando eventos. ID Usuario actual: $idUsuario ===");
    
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
      throw Exception('Error al eliminar el evento: ${response.statusCode} - ${response.body}');
    }
  }

  Future<EventoDTO?> crearEvento(String nombre, String descripcion, DateTime? fechaInicio, DateTime? fechaFin) async {
    final idUsuario = SessionManager.idUsuario;
    print("=== DEBUG FRONTEND: Creando evento. ID Creador: $idUsuario ===");
    
    // Adjuntamos el ID del usuario creador como parámetro en la URL
    final String urlString = idUsuario != null 
        ? '$_baseUrl/eventos?idUsuario=$idUsuario' 
        : '$_baseUrl/eventos';
    final url = Uri.parse(urlString);
    final response = await http.post(url, headers: _getAuthHeaders(), body: jsonEncode({
      'nombre': nombre,
      'descripcion': descripcion,
      'fechaInicioVotacion': fechaInicio?.toIso8601String(),
      'fechaFinVotacion': fechaFin?.toIso8601String(),
    }));
    
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      try {
        return EventoDTO.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
      } catch (e) {
        print('Aviso: respuesta de creación de evento no es JSON válido o está vacía: $e');
        return null;
      }
    }
    throw Exception('Error al crear evento (${response.statusCode}): ${response.body}');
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
    if (response.statusCode >= 400) throw Exception('Error al editar evento (${response.statusCode})');
  }

  Future<List<ParticipanteDTO>> obtenerParticipantes(int idEvento) async {
    final url = Uri.parse('$_baseUrl/eventos/$idEvento/participantes');
    final response = await http.get(url, headers: _getAuthHeaders());
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return [];
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((json) => ParticipanteDTO.fromJson(json)).toList();
    }
    throw Exception('Error al obtener participantes (${response.statusCode})');
  }

  Future<void> actualizarRolParticipante(int idParticipante, String nuevoRol) async {
    // El backend espera el rol por query parameter (?nuevoRol=ROL) y la ruta bajo /eventos/participantes/
    final url = Uri.parse('$_baseUrl/eventos/participantes/$idParticipante?nuevoRol=${nuevoRol.toUpperCase()}');
    final response = await http.put(url, headers: _getAuthHeaders());
    if (response.statusCode >= 400) throw Exception('Error al actualizar rol (${response.statusCode})');
  }

  Future<void> eliminarParticipante(int idParticipante) async {
    final url = Uri.parse('$_baseUrl/eventos/participantes/$idParticipante');
    final response = await http.delete(url, headers: _getAuthHeaders());
    if (response.statusCode >= 400) throw Exception('Error al eliminar participante (${response.statusCode})');
  }

  Future<void> asignarParticipante(int idEvento, String email, String rol) async {
    // Usamos el endpoint correcto de EventoController (/api/eventos/{idEvento}/participantes)
    final url = Uri.parse('$_baseUrl/eventos/$idEvento/participantes');
    final response = await http.post(url, headers: _getAuthHeaders(), body: jsonEncode({
      'email': email,
      'rol': rol.toUpperCase(),
    }));
    if (response.statusCode >= 400) throw Exception('Error al asignar participante (${response.statusCode}): ${response.body}');
  }
  Future<void> unirseEvento(int idEvento) async {
    final idUsuario = SessionManager.idUsuario;
    if (idUsuario == null) throw Exception('Usuario no autenticado');

    final url = Uri.parse('$_baseUrl/eventos/$idEvento/unirse?idUsuario=$idUsuario');
    final headers = _getAuthHeaders();

    final response = await http.post(url, headers: headers);
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Error al unirse al evento');
    }
  }

  Future<void> asignarRolAUsuario(int idEvento, int idUsuario, String rol) async {
    final url = Uri.parse('$_baseUrl/eventos/$idEvento/asignar-rol?idUsuario=$idUsuario&rol=$rol');
    final response = await http.post(url, headers: _getAuthHeaders());
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Error al asignar rol: ${response.statusCode}');
    }
  }
}