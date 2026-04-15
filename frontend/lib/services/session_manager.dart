class SessionManager {
  
  // Mantiene los datos del usuario logueado en memoria.
  static int? idUsuario;
  static int? idParticipante;
  static String rol = 'Invitado';
  static String nombre = 'Usuario';

  static void login(int idU, int idP, String r, String n) {
    idUsuario = idU;
    idParticipante = idP;
    rol = r;
    nombre = n;
  }
}