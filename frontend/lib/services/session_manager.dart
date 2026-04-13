class SessionManager {
  
  // Datos simulados del usuario actual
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