import 'package:flutter/material.dart';
import '../services/session_manager.dart';
import 'home_page.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Votify - Selector de Perfil', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 30),
            _botonLogin(context, 'Entrar como Administrador', 1, 100, 'Administrador'),
            _botonLogin(context, 'Entrar como Jurado (Juez Principal)', 2, 200, 'Jurado'),
            _botonLogin(context, 'Entrar como Participante', 1, 100, 'Participante'),
          ],
        ),
      ),
    );
  }

  Widget _botonLogin(BuildContext context, String texto, int idU, int idP, String rol) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(fixedSize: const Size(300, 50)),
        onPressed: () {
          SessionManager.login(idU, idP, rol, texto.split('(')[0]);
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const HomePage()));
        },
        child: Text(texto),
      ),
    );
  }
}