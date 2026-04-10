import 'package:supabase_flutter/supabase_flutter.dart';

class EventoService {
  // Accedemos al cliente de Supabase ya inicializado en el main.dart
  final _supabase = Supabase.instance.client;

  /// --- 1. OBTENER LISTA DE EVENTOS ---
  /// Trae todos los eventos ordenados por el más reciente
  Future<List<dynamic>> obtenerEventos() async {
    try {
      final data = await _supabase
          .from('evento')
          .select()
          .order('id_evento', ascending: false);
      return data as List<dynamic>;
    } catch (e) {
      print('Error en obtenerEventos: $e');
      return [];
    }
  }

  /// --- 2. ELIMINAR UN EVENTO ---
  /// Borra el evento de la tabla usando su ID único
  Future<void> eliminarEvento(int idEvento) async {
    try {
      await _supabase
          .from('evento')
          .delete()
          .match({'id_evento': idEvento});
    } catch (e) {
      print('Error al eliminar evento: $e');
      throw Exception('No se pudo eliminar el evento.');
    }
  }

  /// --- 3. ASIGNAR PARTICIPANTE POR EMAIL ---
  /// Busca al usuario por email y lo vincula al evento con un rol específico
  Future<void> asignarParticipante(int idEvento, String email, String rol) async {
    try {
      // Paso A: Buscamos el id_usuario asociado a ese email
      final usuario = await _supabase
          .from('usuario')
          .select('id_usuario')
          .eq('email', email)
          .single();

      final String idUsuario = usuario['id_usuario'];

      // Paso B: Insertamos en la tabla intermedia de participantes
      // Forzamos el rol a mayúsculas para evitar errores con las reglas de la DB (CHECK)
      await _supabase.from('participante_evento').insert({
        'id_evento': idEvento,
        'id_usuario': idUsuario,
        'rol': rol.toUpperCase(), 
      });
    } catch (e) {
      print('Error en asignarParticipante: $e');
      // Re-lanzamos el error para que la pantalla pueda mostrar un mensaje al usuario
      rethrow; 
    }
  }

  /// --- 4. ACTUALIZAR ESTADO DEL EVENTO ---
  /// Cambia el estado (ej: 'CREADO', 'ACTIVO', 'FINALIZADO')
  Future<void> actualizarEstado(int idEvento, String nuevoEstado) async {
    try {
      await _supabase
          .from('evento')
          .update({'estado': nuevoEstado})
          .match({'id_evento': idEvento});
    } catch (e) {
      print('Error al actualizar estado: $e');
      throw Exception('Error al cambiar el estado del evento.');
    }
  }

  /// --- 5. CREAR NUEVO EVENTO ---
  /// Inserta un evento básico y devuelve el objeto creado
  Future<void> crearEvento(String nombre, String descripcion) async {
    try {
      await _supabase.from('evento').insert({
        'nombre': nombre,
        'descripcion': descripcion,
        'estado': 'CREADO', // Estado inicial por defecto
      });
    } catch (e) {
      print('Error al crear evento: $e');
      rethrow;
    }
  }

  Future<void> actualizarRolParticipante(int idParticipante, String nuevoRol) async {
    try {
      await _supabase
          .from('participante_evento')
          .update({'rol': nuevoRol.toUpperCase()}) // Siempre en mayúsculas
          .match({'id_participante': idParticipante});
    } catch (e) {
      print('Error al actualizar rol: $e');
      throw Exception('Error al actualizar rol');
    }
  }
}