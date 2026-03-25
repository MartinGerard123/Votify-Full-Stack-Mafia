import 'package:flutter/material.dart';
import 'package:frontend/screens/RankingScreen.dart';
// 1. Importamos la pantalla solo para testear
import 'screens/RankingScreen.dart'; 

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Votify App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      // 2. AQUÍ ESTÁ LA CLAVE: Le decimos que la pantalla de inicio es la tuya.
      // Le pasamos el número 1 simulando que queremos ver el ranking del evento 1.
      home: const RankingScreen(idVotacion: 1), 
    );
  }
}