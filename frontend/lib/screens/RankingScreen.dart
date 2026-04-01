import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:frontend/models/RankingDTO.dart';
import 'package:frontend/services/RankingService.dart';

class RankingScreen extends StatefulWidget {
  final int idVotacion;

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
    _rankingFuture = _rankingService.obtenerRanking(widget.idVotacion);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7), // Color de fondo gris claro de Apple
      extendBodyBehindAppBar: true, // Deja que el cristal suba hasta arriba
      appBar: AppBar(
        title: const Text(
          'Resultados',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.5,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white.withOpacity(0.5), // AppBar translúcido
        elevation: 0,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(color: Colors.transparent),
          ),
        ),
      ),
      body: Stack(
        children: [
          // --- Elementos de fondo para que el cristal se note ---
          Positioned(
            top: 100,
            left: -50,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                color: Colors.blueAccent.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: 50,
            right: -50,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                color: Colors.purpleAccent.withOpacity(0.05),
                shape: BoxShape.circle,
              ),
            ),
          ),
          
          // --- Contenido principal ---
          SafeArea(
            child: FutureBuilder<List<RankingDto>>(
              future: _rankingFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Colors.black54,
                      strokeWidth: 2,
                    ),
                  );
                } else if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'No se pudo conectar.\nRevisa el backend.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.red.shade300, fontSize: 14),
                    ),
                  );
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(
                    child: Text(
                      'No hay datos disponibles',
                      style: TextStyle(color: Colors.black54, fontSize: 16),
                    ),
                  );
                }

                final ranking = snapshot.data!;

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                  itemCount: ranking.length,
                  itemBuilder: (context, index) {
                    final proyecto = ranking[index];
                    return _buildGlassCard(proyecto, index);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Widget personalizado para la tarjeta "Liquid Glass"
  Widget _buildGlassCard(RankingDto proyecto, int index) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20), // Bordes redondeados iOS
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15), // Desenfoca lo que hay detrás
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.6), // Cristal blanco semi-transparente
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withOpacity(0.8), // Borde brillante sutil
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              children: [
                // Número / Posición
                Text(
                  '${index + 1}',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w300,
                    color: Colors.black45,
                  ),
                ),
                const SizedBox(width: 20),
                // Título del proyecto
                Expanded(
                  child: Text(
                    proyecto.tituloProyecto,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                
                // Puntuación
                Text(
                  '${proyecto.puntuacionTotal}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(width: 4),
                const Text(
                  'pts',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: Colors.black45,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}