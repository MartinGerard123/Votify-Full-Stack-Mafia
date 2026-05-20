import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/models/ComentarioDTO.dart';
import '../services/session_manager.dart';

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

  @override
  void initState() {
    super.initState();
    _comentariosFuture = _obtenerComentarios();
  }

  Future<List<ComentarioDTO>> _obtenerComentarios() async {
    final url = Uri.parse('http://localhost:8080/api/comentarios?idProyecto=${widget.idProyecto}');
    try {
      final token = SessionManager.token;
      final response = await http.get(url, headers: {
        if (token != null) 'Authorization': 'Bearer $token',
      });
      if (response.statusCode == 200) {
        final List<dynamic> jsonList = json.decode(utf8.decode(response.bodyBytes));
        return jsonList.map((j) => ComentarioDTO.fromJson(j)).toList();
      } else {
        throw Exception('Error al cargar comentarios: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4FA),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0x88FFFFFF),
                border: Border(bottom: BorderSide(color: Colors.white, width: 1.5)),
              ),
            ),
          ),
        ),
        leadingWidth: 72,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20, top: 8, bottom: 8),
          child: InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.8),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: Color(0xFF111827)),
            ),
          ),
        ),
        title: Column(
          children: [
            Text('Comentarios', style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w800, color: const Color(0xFF111827))),
            Text(widget.tituloProyecto, style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF6B7280)), overflow: TextOverflow.ellipsis),
          ],
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16, top: 8, bottom: 8),
            child: InkWell(
              onTap: () => setState(() => _comentariosFuture = _obtenerComentarios()),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.8),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: const Icon(Icons.refresh_rounded, size: 16, color: Color(0xFF6366F1)),
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          _buildBackground(),
          SafeArea(
            child: FutureBuilder<List<ComentarioDTO>>(
              future: _comentariosFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1), strokeWidth: 2.5));
                }
                if (snapshot.hasError) {
                  return _buildErrorState(snapshot.error.toString());
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return _buildEmptyState();
                }
                final comentarios = snapshot.data!;
                return _buildComentariosList(comentarios);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackground() {
    return Stack(
      children: [
        Positioned(
          top: -120, right: -80,
          child: Container(
            width: 400, height: 400,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF6366F1).withOpacity(0.08),
            ),
          ),
        ),
        Positioned(
          bottom: -80, left: -60,
          child: Container(
            width: 350, height: 350,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF2DD4BF).withOpacity(0.08),
            ),
          ),
        ),
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
          child: Container(color: Colors.transparent),
        ),
      ],
    );
  }

  Widget _buildComentariosList(List<ComentarioDTO> comentarios) {
    // Agrupar por categoría
    final Map<String, List<ComentarioDTO>> porCategoria = {};
    for (final c in comentarios) {
      porCategoria.putIfAbsent(c.categoria, () => []).add(c);
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header de resumen
          Container(
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.6),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white, width: 1.5),
              boxShadow: [BoxShadow(color: const Color(0xFF6366F1).withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 6))],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF6366F1), Color(0xFF818CF8)]),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.chat_bubble_rounded, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${comentarios.length} comentario${comentarios.length != 1 ? 's' : ''}',
                        style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800, color: const Color(0xFF111827))),
                    Text('${porCategoria.length} categoría${porCategoria.length != 1 ? 's' : ''}',
                        style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF6B7280))),
                  ],
                ),
              ],
            ),
          ),

          // Comentarios agrupados por categoría
          ...porCategoria.entries.map((entry) => _buildCategoriaSection(entry.key, entry.value)),
        ],
      ),
    );
  }

  Widget _buildCategoriaSection(String categoria, List<ComentarioDTO> comentarios) {
    final color = _categoriaColor(categoria);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(color: color.withOpacity(0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Text(categoria, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text('${comentarios.length}', style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF9CA3AF), fontWeight: FontWeight.w500)),
            ],
          ),
        ),
        ...comentarios.map((c) => _buildComentarioCard(c, color)),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildComentarioCard(ComentarioDTO comentario, Color accentColor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.72),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 3,
            height: 48,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [accentColor, accentColor.withOpacity(0.2)],
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              comentario.comentario,
              style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF374151), height: 1.6),
            ),
          ),
        ],
      ),
    );
  }

  Color _categoriaColor(String categoria) {
    final cat = categoria.toLowerCase();
    if (cat.contains('diseño') || cat.contains('visual')) return const Color(0xFF6366F1);
    if (cat.contains('innovac') || cat.contains('idea')) return const Color(0xFFEC4899);
    if (cat.contains('técni') || cat.contains('tecni') || cat.contains('implementa')) return const Color(0xFF2DD4BF);
    if (cat.contains('impacto') || cat.contains('social')) return const Color(0xFF059669);
    if (cat.contains('present') || cat.contains('exposi')) return const Color(0xFFD97706);
    if (cat.contains('mejora') || cat.contains('feedback')) return const Color(0xFF8B5CF6);
    // hash del nombre para consistencia
    final hash = categoria.codeUnits.fold(0, (a, b) => a + b);
    final colors = [
      const Color(0xFF6366F1), const Color(0xFF2DD4BF), const Color(0xFFEC4899),
      const Color(0xFFD97706), const Color(0xFF059669), const Color(0xFF8B5CF6),
    ];
    return colors[hash % colors.length];
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.6),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: const Icon(Icons.chat_bubble_outline_rounded, size: 36, color: Color(0xFF9CA3AF)),
          ),
          const SizedBox(height: 20),
          Text('Sin comentarios aún', style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w700, color: const Color(0xFF111827))),
          const SizedBox(height: 6),
          Text('Los comentarios aparecerán aquí\ncuando los evaluadores los dejen.', style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF6B7280), height: 1.5), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(20)),
              child: const Icon(Icons.wifi_off_rounded, color: Color(0xFFEF4444), size: 32),
            ),
            const SizedBox(height: 16),
            Text('No se pudieron cargar los comentarios', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700, color: const Color(0xFF111827)), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(error, style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF9CA3AF)), textAlign: TextAlign.center),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => setState(() => _comentariosFuture = _obtenerComentarios()),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Reintentar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6366F1),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
