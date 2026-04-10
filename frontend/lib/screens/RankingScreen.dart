import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:frontend/models/RankingDTO.dart';
import 'package:frontend/models/EventoDto.dart';
import 'package:frontend/models/VotacionDto.dart';
import 'package:frontend/services/RankingService.dart';

class RankingScreen extends StatefulWidget {
  const RankingScreen({super.key});

  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> {
  final RankingService _rankingService = RankingService();

  // Variables de estado para los selectores
  List<EventoDto> _eventos = [];
  int? _eventoSeleccionado;

  List<VotacionDto> _votaciones = [];
  int? _votacionSeleccionada;

  Future<List<RankingDto>>? _rankingFuture;

  @override
  void initState() {
    super.initState();
    _cargarEventos(); // Carga inicial de eventos desde el backend
  }

  // 1. Carga la lista de eventos
  void _cargarEventos() async {
    try {
      final eventos = await _rankingService.obtenerEventos();
      setState(() {
        _eventos = eventos.cast<EventoDto>();
      });
    } catch (e) {
      debugPrint("Error cargando eventos: $e");
    }
  }

  // 2. Al elegir evento, carga sus votaciones
  void _alSeleccionarEvento(int? idEvento) async {
    setState(() {
      _eventoSeleccionado = idEvento;
      _votacionSeleccionada = null; // Resetea selección anterior
      _rankingFuture = null; // Oculta ranking anterior
      _votaciones = [];
    });

    if (idEvento != null) {
      try {
        final votaciones = await _rankingService.obtenerVotacionesPorEvento(idEvento);
        setState(() {
          _votaciones = votaciones.cast<VotacionDto>();
        });
      } catch (e) {
        debugPrint("Error cargando votaciones: $e");
      }
    }
  }

  // 3. Al elegir votación, dispara el cálculo del ranking
  void _alSeleccionarVotacion(int? idVotacion) {
    setState(() {
      _votacionSeleccionada = idVotacion;
      if (idVotacion != null) {
        _rankingFuture = _rankingService.obtenerRanking(idVotacion);
      } else {
        _rankingFuture = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          'Votify Analytics',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: Colors.white.withOpacity(0.5),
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
          // Fondo decorativo Apple Style
          _buildBackgroundDecor(),
          
          SafeArea(
            child: Column(
              children: [
                // --- ZONA DE FILTROS (Liquid Glass) ---
                _buildFiltersCard(),

                // --- ZONA DEL RANKING ---
                Expanded(
                  child: _rankingFuture == null
                      ? const Center(
                          child: Text(
                            'Selecciona un evento y una categoría\npara visualizar el ranking',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.black45, fontSize: 16),
                          ),
                        )
                      : FutureBuilder<List<RankingDto>>(
                          future: _rankingFuture,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator(color: Colors.black54));
                            } else if (snapshot.hasError) {
                              return const Center(child: Text('Error al conectar con el backend'));
                            } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                              return const Center(child: Text('No hay datos disponibles para esta votación'));
                            }

                            final ranking = snapshot.data!;
                            return ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                              itemCount: ranking.length,
                              itemBuilder: (context, index) => _buildGlassCard(ranking[index], index),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Widget para los selectores con estilo minimalista
  Widget _buildFiltersCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.6),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.8)),
      ),
      child: Column(
        children: [
          DropdownButtonFormField<int>(
            decoration: const InputDecoration(labelText: 'Evento', border: InputBorder.none),
            initialValue: _eventoSeleccionado,
            hint: const Text("Elige un evento"),
            items: _eventos.map((e) => DropdownMenuItem(value: e.id, child: Text(e.nombre))).toList(),
            onChanged: _alSeleccionarEvento,
          ),
          const Divider(),
          DropdownButtonFormField<int>(
            decoration: const InputDecoration(labelText: 'Categoría', border: InputBorder.none),
            initialValue: _votacionSeleccionada,
            hint: const Text("Elige la votación"),
            items: _votaciones.map((v) => DropdownMenuItem(value: v.id, child: Text(v.tipo))).toList(),
            onChanged: _alSeleccionarVotacion,
            disabledHint: const Text('Selecciona un evento primero'),
          ),
        ],
      ),
    );
  }

  // Reutilizamos tu tarjeta de cristal para los resultados
  Widget _buildGlassCard(RankingDto proyecto, int index) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.6),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.8)),
            ),
            child: Row(
              children: [
                Text('${index + 1}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w300)),
                const SizedBox(width: 20),
                Expanded(child: Text(proyecto.tituloProyecto, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500))),
                Text('${proyecto.puntuacionTotal}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Text(' pts', style: TextStyle(fontSize: 12, color: Colors.black45)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBackgroundDecor() {
    return Stack(
      children: [
        Positioned(top: 100, left: -50, child: Container(width: 200, height: 200, decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.1), shape: BoxShape.circle))),
        Positioned(bottom: 50, right: -50, child: Container(width: 250, height: 250, decoration: BoxDecoration(color: Colors.purpleAccent.withOpacity(0.05), shape: BoxShape.circle))),
      ],
    );
  }
}