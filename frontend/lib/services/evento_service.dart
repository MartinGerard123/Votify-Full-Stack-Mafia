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
      final emailLimpio = email.trim().toLowerCase();
      
      // 1. Buscamos al usuario
      final res = await _supabase
          .from('usuario')
          .select('id_usuario')
          .eq('email', emailLimpio)
          .maybeSingle(); // Usamos maybeSingle para que no explote si no hay nada

      if (res == null) {
        throw Exception('Usuario no encontrado');
      }

      // 2. Extraemos el ID como int (esto arregla el TypeError)
      final int idUsuario = res['id_usuario']; 

      // 3. Insertamos con el ROL EXACTO que pide tu DB
      // Importante: No aplicamos toUpperCase() aquí
      await _supabase.from('participante_evento').insert({
        'id_evento': idEvento,
        'id_usuario': idUsuario,
        'rol': rol, 
      });
      
    } catch (e) {
      print('ERROR EN ASIGNAR: $e');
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
    if (nombre.isEmpty) throw "El nombre no puede estar vacío";

    await _supabase.from('evento').insert({
      'nombre': nombre,
      'descripcion': descripcion,
      'estado': 'CREADO',
    });
    print("¡Evento creado con éxito!");
  } catch (e) {
    // Esto evita que la app colapse y te dice el error en la consola
    print("ERROR AL CREAR EVENTO: $e");
    rethrow; 
  }
}

  Future<void> actualizarRolParticipante(int idParticipante, String nuevoRol) async {
    try {
      // IMPORTANTE: nuevoRol debe ir TAL CUAL (ej: "Jurado")
      // Tu base de datos fallará si envías "JURADO" o "jurado"
      await _supabase
          .from('participante_evento')
          .update({'rol': nuevoRol}) 
          .match({'id_participante': idParticipante});
          
      print('Rol actualizado en la DB a: $nuevoRol');
    } catch (e) {
      print('ERROR AL ACTUALIZAR ROL EN SERVICE: $e');
      rethrow;
    }
  }
}