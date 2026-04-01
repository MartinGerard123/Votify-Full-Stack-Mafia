import 'package:flutter/material.dart';
import 'package:frontend/screens/RankingScreen.dart'; 

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Votify App',
      debugShowCheckedModeBanner: false, // Quita la etiqueta de debug
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      // LA CLAVE: Ahora RankingScreen no lleva paréntesis con ID
      // Entra "limpia" y ella se encarga de cargar todo.
      home: const RankingScreen(), 
    );
  }
}