import 'package:flutter/material.dart';
import 'package:frontend/models/RankingDTO.dart';
import 'package:frontend/services/RankingService.dart';

class RankingScreen extends StatefulWidget {
  final int idVotacion; // Recibimos de qué votación queremos el ranking

  const RankingScreen({super.key, required this.idVotacion});

  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> {
  final RankingService _rankingService = RankingService();
  late Future<List<RankingDto>> _rankingFuture;

  @override
  void initState() {
    super.initState();
    // Al abrir la pantalla, disparamos la petición al backend
    _rankingFuture = _rankingService.obtenerRanking(widget.idVotacion);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🏆 Resultados Finales'),
        backgroundColor: Colors.blueAccent,
      ),
      body: FutureBuilder<List<RankingDto>>(
        future: _rankingFuture,
        builder: (context, snapshot) {
          // Estado 1: Cargando
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } 
          // Estado 2: Error
          else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } 
          // Estado 3: Sin datos
          else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('Aún no hay votos registrados.'));
          }

          // Estado 4: ¡Éxito! Tenemos datos y los pintamos
          final ranking = snapshot.data!;

          return ListView.builder(
            itemCount: ranking.length,
            itemBuilder: (context, index) {
              final proyecto = ranking[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.amber,
                    child: Text('${index + 1}'), // Posición en el ranking
                  ),
                  title: Text(
                    proyecto.tituloProyecto,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  trailing: Text(
                    '${proyecto.puntuacionTotal} pts',
                    style: const TextStyle(fontSize: 16, color: Colors.green),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}