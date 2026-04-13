import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/services/session_manager.dart';

class ProyectoItem {
  final int id;
  final String titulo;
  final String? descripcion;

  ProyectoItem({required this.id, required this.titulo, this.descripcion});

  factory ProyectoItem.fromJson(Map<String, dynamic> json) => ProyectoItem(
        id: json['id'],
        titulo: json['titulo'] ?? '',
        descripcion: json['descripcion'],
      );
}

class RegistrarCompetidorScreen extends StatefulWidget {
  const RegistrarCompetidorScreen({super.key});

  @override
  State<RegistrarCompetidorScreen> createState() =>
      _RegistrarCompetidorScreenState();
}

class _RegistrarCompetidorScreenState
    extends State<RegistrarCompetidorScreen> {
  final String baseUrl = 'http://127.0.0.1:8080/api';
  late Future<List<ProyectoItem>> _proyectosFuture;
  final Set<int> _uniendose = {};

  @override
  void initState() {
    super.initState();
    _proyectosFuture = _cargarProyectos();
  }

  Future<List<ProyectoItem>> _cargarProyectos() async {
    final response = await http.get(Uri.parse('$baseUrl/proyectos'));
    if (response.statusCode == 200) {
      List<dynamic> jsonList = json.decode(response.body);
      return jsonList.map((j) => ProyectoItem.fromJson(j)).toList();
    }
    throw Exception('Error al cargar proyectos');
  }

  Future<void> _unirseAProyecto(int idProyecto) async {
    if (SessionManager.idUsuario == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: no hay usuario conectado'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _uniendose.add(idProyecto));

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/proyectos/$idProyecto/participantes'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'idUsuario': SessionManager.idUsuario}),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('¡Te has unido al proyecto con éxito!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error al unirse al proyecto'),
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
      if (mounted) setState(() => _uniendose.remove(idProyecto));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          'Unirse a un Proyecto',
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
            child: FutureBuilder<List<ProyectoItem>>(
              future: _proyectosFuture,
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
                      'No hay proyectos disponibles',
                      style: TextStyle(color: Colors.black45, fontSize: 16),
                    ),
                  );
                }

                final proyectos = snapshot.data!;
                return ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: proyectos.length,
                  itemBuilder: (context, index) {
                    final proyecto = proyectos[index];
                    return _buildProyectoCard(proyecto);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProyectoCard(ProyectoItem proyecto) {
    final bool cargando = _uniendose.contains(proyecto.id);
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
                        proyecto.titulo,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      if (proyecto.descripcion != null &&
                          proyecto.descripcion!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          proyecto.descripcion!,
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
                    onPressed: cargando ? null : () => _unirseAProyecto(proyecto.id),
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