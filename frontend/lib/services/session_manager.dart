import 'package:shared_preferences/shared_preferences.dart';

class SessionManager {
  
  // Mantiene los datos del usuario logueado en memoria.
  static int? idUsuario;
  static String? nombre;
  static String? token;
  static String? avatarUrl;

  // Solo guardamos datos globales del usuario al hacer login.
  static Future<void> login(int idU, String n, String t, {String? avatar}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('idUsuario', idU);
    await prefs.setString('nombre', n);
    await prefs.setString('token', t);
    if (avatar != null) await prefs.setString('avatarUrl', avatar);

    _loadFromPrefs(prefs);
  }

  // Limpiamos los datos al hacer logout (solo claves de sesión, no preferencias de usuario)
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('idUsuario');
    await prefs.remove('nombre');
    await prefs.remove('token');
    await prefs.remove('avatarUrl');

    idUsuario = null;
    nombre = null;
    token = null;
    avatarUrl = null;
  }

  // Método útil para comprobar si ya hay sesión al iniciar la app
  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString('token') != null) {
      _loadFromPrefs(prefs);
      return true;
    }
    return false;
  }

  static void _loadFromPrefs(SharedPreferences prefs) {
    idUsuario = prefs.getInt('idUsuario');
    nombre = prefs.getString('nombre');
    token = prefs.getString('token');
    avatarUrl = prefs.getString('avatarUrl');
  }
}