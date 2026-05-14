import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:frontend/screens/home_page.dart';
import 'package:frontend/screens/RegistrarProyectoScreen.dart';
import 'package:frontend/screens/VerComentariosScreen.dart';
import 'package:frontend/screens/login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://bginffcxdcpharuyudhu.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJnaW5mZmN4ZGNwaGFydXl1ZGh1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzI2MDQwNjEsImV4cCI6MjA4ODE4MDA2MX0.NycUXSWtI1e_0kLJEM0rhvU6O-xugVP2iO0Vjbm93CY',
  );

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
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('es', 'ES'),
      ],
      home: const LoginScreen(),
      routes: {
        '/registrar-proyecto': (context) => const RegistrarProyectoScreen(
              idEvento: 1,
              nombreEvento: 'Evento de prueba',
            ),
        '/ver-comentarios': (context) => VerComentariosScreen(
              idProyecto: 1,
              tituloProyecto: 'Proyecto de prueba',
            ),
      },
    );
  }
}       