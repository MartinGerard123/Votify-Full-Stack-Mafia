import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../services/session_manager.dart';

class EventoItem {
  final int id;
  final String nombre;
  final String? descripcion;

  EventoItem({required this.id, required this.nombre, this.descripcion});

  factory EventoItem.fromJson(Map<String, dynamic> json) => EventoItem(
        id: json['id'],
        nombre: json['nombre'] ?? '',
        descripcion: json['descripcion'],
      );
}

class AsociarEventoScreen extends StatefulWidget {
  const AsociarEventoScreen({super.key});

  @override
  State<AsociarEventoScreen> createState() => _AsociarEventoScreenState();
}

class _AsociarEventoScreenState extends State<AsociarEventoScreen> {
  final String baseUrl = 'http://127.0.0.1:8080/api';
  late Future<List<EventoItem>> _eventosFuture;
  final Set<int> _uniendose = {};

  @override
  void initState() {
    super.initState();
    _eventosFuture = _cargarEventos();
  }

  Future<List<EventoItem>> _cargarEventos() async {
    final response = await http.get(Uri.parse('$baseUrl/eventos'));
    if (response.statusCode == 200) {
      List<dynamic> jsonList = json.decode(response.body);
      return jsonList.map((j) => EventoItem.fromJson(j)).toList();
    }
    throw Exception('Error al cargar eventos');
  }

  Future<void> _unirseAEvento(int idEvento) async {
    if (SessionManager.idUsuario == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: no hay usuario conectado'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _uniendose.add(idEvento));

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/participante-evento'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'idUsuario': SessionManager.idUsuario,
          'idEvento': idEvento,
          'rol': 'PARTICIPANTE', // Asignamos PARTICIPANTE por defecto temporalmente
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('¡Te has unido al evento con éxito!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error al unirse al evento'),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error de conexión'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _uniendose.remove(idEvento));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          'Unirse a un Evento',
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
          _buildBackgroundDecor(),
          SafeArea(
            child: FutureBuilder<List<EventoItem>>(
              future: _eventosFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.black54),
                  );
                } else if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(
                    child: Text(
                      'No hay eventos disponibles',
                      style: TextStyle(color: Colors.black45, fontSize: 16),
                    ),
                  );
                }

                final eventos = snapshot.data!;
                return ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: eventos.length,
                  itemBuilder: (context, index) {
                    return _buildEventoCard(eventos[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventoCard(EventoItem evento) {
    final bool cargando = _uniendose.contains(evento.id);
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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        evento.nombre,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      if (evento.descripcion != null &&
                          evento.descripcion!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          evento.descripcion!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black54,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  height: 40,
                  child: ElevatedButton(
                    onPressed: cargando ? null : () => _unirseAEvento(evento.id),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black87,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: cargando
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text('Unirse'),
                  ),
                ),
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
      ],
    );
  }
}