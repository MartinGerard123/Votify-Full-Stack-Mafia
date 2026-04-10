/* import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; 
import 'package:frontend/screens/RankingScreen.dart'; 

// 1. Convertimos el main en asíncrono (async)
Future<void> main() async {
  // 2. Avisamos a Flutter que vamos a inicializar cosas antes de arrancar
  WidgetsFlutterBinding.ensureInitialized();

  // 3. Encendemos el motor de Supabase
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
      title: 'Votify App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const RankingScreen(), 
    );
  }
} */

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:frontend/screens/home_page.dart'; // <--- OJO: Que la ruta sea correcta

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
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const HomePage(), // <--- Aquí arranca tu parte
    );
  }
}