import 'package:flutter/material.dart';
import 'package:frontend/screens/home_page.dart';
import 'package:frontend/screens/login_screen.dart';
import 'package:frontend/screens/RegistrarProyectoScreen.dart';
import 'package:frontend/screens/VerComentariosScreen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Votify',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const RegistrarProyectoScreen(), 
      routes: {
        '/registrar-proyecto': (context) => const RegistrarProyectoScreen(),
        '/ver-comentarios': (context) => VerComentariosScreen(
              idProyecto: 1,
              tituloProyecto: 'Proyecto de prueba',
            ),
      },
    );
  }
}