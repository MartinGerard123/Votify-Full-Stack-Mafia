import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class ComentarioDTO {
  final String evaluador;
  final String comentario;

  ComentarioDTO({required this.evaluador, required this.comentario});

  factory ComentarioDTO.fromJson(Map<String, dynamic> json) => ComentarioDTO(
        evaluador: json['evaluador'] ?? 'Evaluador',
        comentario: json['comentario'] ?? '',
      );
}

class VerComentariosScreen extends StatefulWidget {
  final int idProyecto;
  final String tituloProyecto;

  const VerComentariosScreen({
    super.key,
    required this.idProyecto,
    required this.tituloProyecto,
  });

  @override
  State<VerComentariosScreen> createState() => _VerComentariosScreenState();
}

class _VerComentariosScreenState extends State<VerComentariosScreen> {
  late Future<List<ComentarioDTO>> _comentariosFuture;
  final Map<int, TextEditingController> _notasControllers = {};

  @override
  void initState() {
    super.initState();
    _comentariosFuture = _obtenerComentarios();
  }

  @override
  void dispose() {
    for (var c in _notasControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<List<ComentarioDTO>> _obtenerComentarios() async {
    final url = Uri.parse(
        'http://localhost:8080/api/comentarios?idProyecto=${widget.idProyecto}');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        List<dynamic> jsonList = json.decode(response.body);
        return jsonList.map((j) => ComentarioDTO.fromJson(j)).toList();
      } else {
        throw Exception('Error al cargar comentarios');
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          widget.tituloProyecto,
          style: const TextStyle(
              color: Colors.black87, fontWeight: FontWeight.w600),
          overflow: TextOverflow.ellipsis,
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
            child: FutureBuilder<List<ComentarioDTO>>(
              future: _comentariosFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.black54),
                  );
                } else if (snapshot.hasError) {
                  return Center(
                    child: Text('Error: ${snapshot.error}'),
                  );
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(
                    child: Text(
                      'Aún no hay comentarios para este proyecto',
                      style: TextStyle(color: Colors.black45, fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                final comentarios = snapshot.data!;
                return ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: comentarios.length,
                  itemBuilder: (context, index) {
                    _notasControllers.putIfAbsent(
                        index, () => TextEditingController());
                    return _buildComentarioCard(comentarios[index], index);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComentarioCard(ComentarioDTO comentario, int index) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    comentario.evaluador,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  comentario.comentario,
                  style: const TextStyle(
                    fontSize: 15,
                    color: Colors.black87,
                    height: 1.5,
                  ),
                ),
                const Divider(height: 28, color: Colors.black12),
                const Text(
                  'Mi nota de mejora',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _notasControllers[index],
                  decoration: InputDecoration(
                    hintText: 'Escribe tu nota de mejora aquí...',
                    hintStyle: const TextStyle(
                        color: Colors.black26, fontSize: 13),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.black12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.black12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.black54),
                    ),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.8),
                    contentPadding: const EdgeInsets.all(12),
                  ),
                  maxLines: 3,
                  style: const TextStyle(fontSize: 14),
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
