import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:frontend/models/RankingDTO.dart';
import 'package:frontend/models/EventoDTO.dart';
import 'package:frontend/models/VotacionDTO.dart';
import 'package:frontend/services/RankingService.dart';

class RankingScreen extends StatefulWidget {
  const RankingScreen({super.key});

  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> {
  final RankingService _rankingService = RankingService();

  // Variables de estado para los selectores
  List<EventoDTO> _eventos = [];
  int? _eventoSeleccionado;

  List<VotacionDTO> _votaciones = [];
  int? _votacionSeleccionada;

  Future<List<RankingDTO>>? _rankingFuture;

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
        _eventos = eventos.cast<EventoDTO>();
      });
    } catch (e) {
      debugPrint("Error cargando eventos: $e");
    }
  }

 // 2. Al elegir evento, carga sus votaciones
  void _alSeleccionarEvento(int? idEvento) async {
    // 1. LIMPIEZA TOTAL INMEDIATA
    // Hacemos esto primero para que el desplegable de categorías se quede vacío 
    // y en blanco ANTES de ir al backend.
    setState(() {
      _eventoSeleccionado = idEvento;
      _votacionSeleccionada = null; // Borramos la selección de la categoría
      _votaciones = [];             // Vaciamos la lista de categorías
      _rankingFuture = null;        // Borramos el ranking de la pantalla
    });

    if (idEvento != null) {
      try {
        // 2. PEDIMOS LOS DATOS NUEVOS
        final votaciones = await _rankingService.obtenerVotacionesPorEvento(idEvento);
        
        // 3. ACTUALIZAMOS SOLO SI EL EVENTO SIGUE SIENDO EL MISMO
        // (Por si el usuario hace clic muy rápido en varios eventos)
        if (_eventoSeleccionado == idEvento) {
          setState(() {
            _votaciones = votaciones.cast<VotacionDTO>();
          });
        }
      } catch (e) {
        debugPrint("Error cargando votaciones: $e");
      }
    }
    final votaciones = await _rankingService.obtenerVotacionesPorEvento(idEvento!);

     // 🔥 AÑADE ESTO AQUÍ:
     for (var v in votaciones) {
     print("DEBUG: Recibida Votación ID: ${v.id} - Tipo: ${v.tipo} para el Evento: $idEvento");
     }
  }

  // 3. Al elegir votación, dispara el cálculo del ranking
  void _alSeleccionarVotacion(int? idVotacion) {
    setState(() {
      _votacionSeleccionada = idVotacion;
      if (idVotacion != null) {
        _rankingFuture = _rankingService.obtenerRanking(idVotacion) as Future<List<RankingDTO>>?;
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
                      : FutureBuilder<List<RankingDTO>>(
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
            // 🔥 CORRECCIÓN 1: Usamos 'value' y comprobamos que el ID exista en la lista
            value: _eventos.any((e) => e.id == _eventoSeleccionado) ? _eventoSeleccionado : null,
            hint: const Text("Elige un evento"),
            items: _eventos.map((e) => DropdownMenuItem(value: e.id, child: Text(e.nombre))).toList(),
            onChanged: _alSeleccionarEvento,
          ),
          
          const Divider(),
          
          DropdownButtonFormField<int>(
            decoration: const InputDecoration(labelText: 'Categoría', border: InputBorder.none),
            // 🔥 CORRECCIÓN 2: Lo mismo para las votaciones
            value: _votaciones.any((v) => v.id == _votacionSeleccionada) ? _votacionSeleccionada : null,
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
  Widget _buildGlassCard(RankingDTO proyecto, int index) {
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