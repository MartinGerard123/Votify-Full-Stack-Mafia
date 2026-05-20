import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

// Asegúrate de que esta ruta sea correcta en tu proyecto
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
      backgroundColor: const Color(0xFFF8FAFC), // Fondo más limpio y claro
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.7),
                border: const Border(bottom: BorderSide(color: Color(0xFFE5E7EB), width: 1)),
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
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: Color(0xFF111827)),
            ),
          ),
        ),
        title: Column(
          children: [
            Text('Comentarios del Proyecto', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800, color: const Color(0xFF111827))),
            const SizedBox(height: 2),
            Text(widget.tituloProyecto, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500, color: const Color(0xFF6B7280)), overflow: TextOverflow.ellipsis),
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
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
                ),
                child: const Icon(Icons.refresh_rounded, size: 18, color: Color(0xFF6366F1)),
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
                
                // Centramos y limitamos el ancho para que no se estire en monitores grandes
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 900),
                    child: _buildComentariosList(snapshot.data!),
                  ),
                );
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
            decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF6366F1).withOpacity(0.08)),
          ),
        ),
        Positioned(
          bottom: -80, left: -60,
          child: Container(
            width: 350, height: 350,
            decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF2DD4BF).withOpacity(0.08)),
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
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header de resumen (estilo elegante y redondeado)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            margin: const EdgeInsets.only(bottom: 32),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.85),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [BoxShadow(color: const Color(0xFF6366F1).withOpacity(0.06), blurRadius: 20, offset: const Offset(0, 8))],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.forum_rounded, color: Color(0xFF6366F1), size: 20),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${comentarios.length} comentario${comentarios.length != 1 ? 's' : ''}',
                          style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800, color: const Color(0xFF111827))),
                      Text('Distribuídos en ${porCategoria.length} categoría${porCategoria.length != 1 ? 's' : ''}',
                          style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: const Color(0xFF6B7280))),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9), 
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.shield_outlined, size: 14, color: Color(0xFF64748B)),
                      const SizedBox(width: 6),
                      Text('Anónimo', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF64748B))),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Renderizar cada categoría
          ...porCategoria.entries.map((entry) => _buildCategoriaSection(entry.key, entry.value)),
        ],
      ),
    );
  }

  Widget _buildCategoriaSection(String categoria, List<ComentarioDTO> comentarios) {
    final color = _categoriaColor(categoria);
    return Padding(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Título de la categoría
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: color.withOpacity(0.2)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      Text(categoria.toUpperCase(), style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w800, color: color, letterSpacing: 0.5)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text('${comentarios.length}', style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF9CA3AF), fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          
          // Cuadrícula para optimizar espacio vertical (Responsive)
          LayoutBuilder(
            builder: (context, constraints) {
              // Si la pantalla es ancha (> 600px), usamos 2 columnas. Si es pequeña, 1 columna.
              int crossAxisCount = constraints.maxWidth > 600 ? 2 : 1;
              
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  // Ajustamos la altura dinámica del Grid mediante un aspect ratio aproximado, 
                  // o mejor aún, usamos un Wrap para evitar problemas de altura fija en los textos.
                  mainAxisExtent: 120, // Altura fija de la tarjeta. Si los textos son largos, usa Wrap en su lugar.
                ),
                itemCount: comentarios.length,
                itemBuilder: (context, index) => _buildComentarioCard(comentarios[index], color),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildComentarioCard(ComentarioDTO comentario, Color accentColor) {
    return AnimatedHoverCommentCard(
      accentColor: accentColor,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF1F5F9), width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.format_quote_rounded, size: 24, color: accentColor.withOpacity(0.3)),
            const SizedBox(height: 8),
            Expanded(
              child: Text(
                comentario.comentario,
                style: GoogleFonts.inter(
                  fontSize: 13, 
                  color: const Color(0xFF334155), 
                  fontWeight: FontWeight.w500,
                  height: 1.5,
                ),
                maxLines: 3, // Limitamos a 3 líneas para mantener limpieza, puedes quitarlo si necesitas ver todo
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _categoriaColor(String categoria) {
    final cat = categoria.toLowerCase();
    if (cat.contains('diseño') || cat.contains('visual')) return const Color(0xFF6366F1); // Indigo
    if (cat.contains('innovac') || cat.contains('idea')) return const Color(0xFFEC4899);  // Pink
    if (cat.contains('técni') || cat.contains('tecni') || cat.contains('implementa')) return const Color(0xFF14B8A6); // Teal
    if (cat.contains('impacto') || cat.contains('social')) return const Color(0xFF10B981); // Emerald
    if (cat.contains('present') || cat.contains('exposi')) return const Color(0xFFF59E0B); // Amber
    if (cat.contains('mejora') || cat.contains('feedback')) return const Color(0xFF8B5CF6); // Violet
    
    final hash = categoria.codeUnits.fold(0, (a, b) => a + b);
    final colors = [
      const Color(0xFF6366F1), const Color(0xFF14B8A6), const Color(0xFFEC4899),
      const Color(0xFFF59E0B), const Color(0xFF10B981), const Color(0xFF8B5CF6),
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
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFF1F5F9), width: 2),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: const Icon(Icons.chat_bubble_outline_rounded, size: 36, color: Color(0xFFCBD5E1)),
          ),
          const SizedBox(height: 20),
          Text('Sin comentarios aún', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A))),
          const SizedBox(height: 8),
          Text('Los comentarios aparecerán aquí\ncuando los evaluadores los dejen.', style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF64748B), height: 1.5), textAlign: TextAlign.center),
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
              decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(24)),
              child: const Icon(Icons.wifi_off_rounded, color: Color(0xFFEF4444), size: 36),
            ),
            const SizedBox(height: 20),
            Text('Ocurrió un error', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A)), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(error, style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF64748B)), textAlign: TextAlign.center),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => setState(() => _comentariosFuture = _obtenerComentarios()),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Reintentar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6366F1),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── CLASE PRIVADA: Tarjeta de Comentario Animada ────────────────────────────
class AnimatedHoverCommentCard extends StatefulWidget {
  final Widget child;
  final Color accentColor;

  const AnimatedHoverCommentCard({
    Key? key,
    required this.child,
    required this.accentColor,
  }) : super(key: key);

  @override
  _AnimatedHoverCommentCardState createState() => _AnimatedHoverCommentCardState();
}

class _AnimatedHoverCommentCardState extends State<AnimatedHoverCommentCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        transform: Matrix4.identity()
          ..translate(0.0, _isHovered ? -4.0 : 0.0), // Elevación sutil
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            if (_isHovered)
              BoxShadow(
                color: widget.accentColor.withOpacity(0.12),
                blurRadius: 20,
                offset: const Offset(0, 10),
              )
            else
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: widget.child,
      ),
    );
  }
}