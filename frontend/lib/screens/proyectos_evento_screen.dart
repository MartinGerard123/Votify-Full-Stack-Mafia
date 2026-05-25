import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../widgets/votify_loader.dart';
import '../models/VotacionDTO.dart';
import '../services/session_manager.dart';
import '../services/RankingService.dart';
import '../services/votacion_service.dart';
import 'panel_evaluacion_screen.dart';
import 'VerComentariosScreen.dart';
import 'package:url_launcher/url_launcher.dart';

class ProyectosEventoScreen extends StatefulWidget {
  final int idEvento;
  final String nombreEvento;
  final String estadoEvento;
  final String rolUsuario;

  const ProyectosEventoScreen({
    super.key,
    required this.idEvento,
    required this.nombreEvento,
    required this.estadoEvento,
    required this.rolUsuario,
  });

  @override
  State<ProyectosEventoScreen> createState() => _ProyectosEventoScreenState();
}

class _ProyectosEventoScreenState extends State<ProyectosEventoScreen> {
  final RankingService _rankingService = RankingService();
  List<int> _proyectosVotadosIds = [];
  final VotacionService _votacionService = VotacionService();

  late Future<List<dynamic>> _proyectosFuture;

  List<VotacionDTO> _votaciones = [];
  VotacionDTO? _votacionSeleccionada;
  bool _isLoadingVotaciones = true;
  bool _permiteAutovoto = true;

  @override
  void initState() {
    super.initState();
    _proyectosFuture = _cargarProyectos();
    _cargarVotaciones();
  }

  Future<List<dynamic>> _cargarProyectos() async {
    String url = 'http://127.0.0.1:8080/api/proyectos/evento/${widget.idEvento}?rol=${widget.rolUsuario}';
    if (widget.rolUsuario.toUpperCase() == 'PARTICIPANTE' && SessionManager.idUsuario != null) {
      url += '&idUsuario=${SessionManager.idUsuario}';
    }
    final response = await http.get(Uri.parse(url), headers: {
      'Content-Type': 'application/json; charset=UTF-8',
      'Authorization': 'Bearer ${SessionManager.token}',
    });
    if (response.statusCode == 200) {
      return json.decode(response.body) as List<dynamic>;
    }
    throw Exception('Error al cargar proyectos: ${response.statusCode}');
  }

  Future<void> _cargarVotaciones() async {
    try {
      final votaciones = await _rankingService.obtenerVotacionesPorEvento(widget.idEvento);
      setState(() {
        _votaciones = votaciones.cast<VotacionDTO>();
        _isLoadingVotaciones = false;
        if (_votaciones.isNotEmpty) {
          _votacionSeleccionada = _votaciones.first;
        }
      });

      if (_votaciones.isNotEmpty) {
        // Cargar estado de autovoto y votos ya emitidos para la votación inicial
        try {
          final datos = await _votacionService.obtenerPorId(_votaciones.first.id);
          if (mounted) {
            setState(() {
              _permiteAutovoto = datos?['permiteAutovoto'] == true;
            });
          }
        } catch (_) {}
        // Cargar proyectos ya votados para mostrar el estado correcto desde el inicio
        await _cargarProyectosVotados();
      }
    } catch (e) {
      setState(() { _isLoadingVotaciones = false; });
      debugPrint("Error al cargar votaciones: $e");
    }
  }

  bool _puedeVerInterfazVotacion() {
    if (widget.rolUsuario == 'ORGANIZADOR') return false;
    if (widget.rolUsuario == 'PUBLICO' && widget.estadoEvento != 'ACTIVO') return false;
    return true;
  }

  Future<void> _aprobarProyecto(int idProyecto) async {
    try {
      final url = Uri.parse('http://127.0.0.1:8080/api/proyectos/$idProyecto/aprobar');
      final response = await http.patch(url, headers: {
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Bearer ${SessionManager.token}',
      });
      if (response.statusCode == 200) {
        setState(() {
          _proyectosFuture = _cargarProyectos();
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Proyecto aprobado y ahora es visible públicamente.'),
              backgroundColor: Color(0xFF10B981),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error al aprobar proyecto: $e');
    }
  }

  Future<void> _cargarProyectosVotados() async {
    if (_votacionSeleccionada == null) return;

    try {
      final int? idUsuario = await SessionManager.idUsuario;
      if (idUsuario == null) return;

      final url = Uri.parse(
        'http://127.0.0.1:8080/api/votaciones/${_votacionSeleccionada!.id}/proyectos-votados/usuario/$idUsuario',
      );
      final response = await http.get(url, headers: {
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Bearer ${SessionManager.token}',
      });

      if (response.statusCode == 200) {
        final List<dynamic> datos = json.decode(response.body);
        setState(() {
          _proyectosVotadosIds = datos.map((e) => (e as num).toInt()).toList();
        });
      }
    } catch (e) {
      debugPrint("Error al cargar proyectos votados: $e");
    }
  }

  bool _puedeVotarEnCategoriaActual() {
    if (!_puedeVerInterfazVotacion() || _votacionSeleccionada == null) return false;
    if (_votacionSeleccionada!.estado != 'ACTIVA' && _votacionSeleccionada!.estado != 'PAUSADA') return false;
    if (widget.rolUsuario == 'JURADO') return _votacionSeleccionada!.votacionExperta;
    if (widget.rolUsuario == 'PARTICIPANTE' || widget.rolUsuario == 'PUBLICO') {
      return _votacionSeleccionada!.votacionPopular;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final mostrarInterfaz = _puedeVerInterfazVotacion();

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4FA),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        toolbarHeight: 80, // Añadimos más altura para que respire
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.5),
                border: const Border(bottom: BorderSide(color: Colors.white, width: 1.5)),
              ),
            ),
          ),
        ),
        leadingWidth: 80,
        leading: Padding(
          padding: const EdgeInsets.only(left: 24.0, top: 16, bottom: 16), // Centramos el botón en la nueva altura
          child: InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.8),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(color: const Color(0xFF2DD4BF).withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))
                ]
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Color(0xFF111827)),
            ),
          ),
        ),
        title: Padding(
          padding: const EdgeInsets.only(left: 8.0), // Un poco de aire desde el botón de retroceso
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                mostrarInterfaz ? 'Proceso de Votación' : 'Explorar Proyectos',
                style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w800, color: const Color(0xFF111827), letterSpacing: -0.5),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.event_note_rounded, size: 14, color: Color(0xFF2DD4BF)),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      widget.nombreEvento,
                      style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: const Color(0xFF6B7280)),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      body: Stack(
        children: [
          // ─── Fondo Dinámico Consistente (Apple Style) ──────────────
          _buildDynamicBackground(),

          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (mostrarInterfaz) _buildCategorySelector(),
                Expanded(
                  child: FutureBuilder<List<dynamic>>(
                    future: _proyectosFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: VotifyLoader());
                      } else if (snapshot.hasError) {
                        return Center(
                          child: Text('Error: ${snapshot.error}', style: GoogleFonts.inter(color: const Color(0xFF6B7280))),
                        );
                      } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                        return _buildEmptyState();
                      }
                      final proyectos = snapshot.data!;

                      if (proyectos.isEmpty) return _buildEmptyState();

                      final esOrganizador = widget.rolUsuario == 'ORGANIZADOR';
                      final esParticipante = widget.rolUsuario == 'PARTICIPANTE';
                      final aprobados = proyectos.where((p) => p['aprobado'] == true).toList();
                      final pendientes = proyectos.where((p) => p['aprobado'] != true).toList();
                      final mostrarPendientes = (esOrganizador || esParticipante) && pendientes.isNotEmpty;

                      const gridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 400,
                        crossAxisSpacing: 24,
                        mainAxisSpacing: 24,
                        childAspectRatio: 0.85,
                      );

                      return CustomScrollView(
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(32, 32, 32, 0),
                            sliver: SliverToBoxAdapter(child: Container()),
                          ),

                          // ── Header aprobados (solo si hay pendientes visibles) ──
                          if (mostrarPendientes)
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(32, 0, 32, 16),
                              sliver: SliverToBoxAdapter(
                                child: Row(children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFECFDF5),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: const Color(0xFF6EE7B7)),
                                    ),
                                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                                      const Icon(Icons.check_circle_rounded, size: 14, color: Color(0xFF059669)),
                                      const SizedBox(width: 6),
                                      Text('Aprobados (${aprobados.length})',
                                          style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF059669))),
                                    ]),
                                  ),
                                ]),
                              ),
                            ),

                          // ── Grid aprobados ──
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            sliver: SliverGrid(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final p = mostrarPendientes ? aprobados[index] : proyectos[index];
                                  final bool yaVotado = _proyectosVotadosIds.contains(p['id']);
                                  return _buildProjectCard(p, yaVotado, mostrarInterfaz);
                                },
                                childCount: mostrarPendientes ? aprobados.length : proyectos.length,
                              ),
                              gridDelegate: gridDelegate,
                            ),
                          ),

                          // ── Header pendientes ──
                          if (mostrarPendientes)
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(32, 32, 32, 16),
                              sliver: SliverToBoxAdapter(
                                child: Row(children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEF3C7),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: const Color(0xFFFDE68A)),
                                    ),
                                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                                      const Icon(Icons.hourglass_top_rounded, size: 14, color: Color(0xFFD97706)),
                                      const SizedBox(width: 6),
                                      Text(
                                        esOrganizador ? 'Pendientes de aprobación (${pendientes.length})' : 'Pendientes (${pendientes.length})',
                                        style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFFD97706)),
                                      ),
                                    ]),
                                  ),
                                ]),
                              ),
                            ),

                          // ── Grid pendientes ──
                          if (mostrarPendientes)
                            SliverPadding(
                              padding: const EdgeInsets.symmetric(horizontal: 32),
                              sliver: SliverGrid(
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                    final p = pendientes[index];
                                    final bool yaVotado = _proyectosVotadosIds.contains(p['id']);
                                    return _buildProjectCard(p, yaVotado, mostrarInterfaz);
                                  },
                                  childCount: pendientes.length,
                                ),
                                gridDelegate: gridDelegate,
                              ),
                            ),

                          // Padding inferior
                          const SliverToBoxAdapter(child: SizedBox(height: 32)),
                        ],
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

  Widget _buildDynamicBackground() {
    return Stack(
      children: [
        Positioned(
          top: -50, right: -100,
          child: Container(
            width: 500, height: 500,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF2DD4BF).withOpacity(0.12),
            ),
          ),
        ),
        Positioned(
          bottom: -150, left: -50,
          child: Container(
            width: 450, height: 450,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFEC4899).withOpacity(0.10),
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

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.6),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(color: const Color(0xFF2DD4BF).withOpacity(0.1), blurRadius: 40, offset: const Offset(0, 10))
              ],
            ),
            child: const Icon(Icons.rocket_launch_rounded, color: Color(0xFF9CA3AF), size: 48),
          ),
          const SizedBox(height: 24),
          Text('Sin proyectos registrados', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700, color: const Color(0xFF111827))),
          const SizedBox(height: 8),
          Text('Aún no hay proyectos participando en este evento.', style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF6B7280))),
        ],
      ),
    );
  }

  Widget _buildCategorySelector() {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.6),
            border: const Border(bottom: BorderSide(color: Colors.white, width: 1.5)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Selecciona una Categoría', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: const Color(0xFF374151))),
              const SizedBox(height: 12),
              if (_isLoadingVotaciones)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: VotifyLoader(dotSize: 7),
                )
              else if (_votaciones.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2).withOpacity(0.8),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Text('Sin categorías configuradas para votación.', style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFFDC2626), fontWeight: FontWeight.w500)),
                )
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: _votaciones.map((v) {
                      final bool isSelected = _votacionSeleccionada?.id == v.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: InkWell(
                          onTap: () async {
                            setState(() {
                              _votacionSeleccionada = v;
                              _proyectosVotadosIds = [];
                            });
                            _cargarProyectosVotados();
                            try {
                              final datos = await _votacionService.obtenerPorId(v.id);
                              if (mounted) setState(() => _permiteAutovoto = datos?['permiteAutovoto'] == true);
                            } catch (_) {}
                          },
                          borderRadius: BorderRadius.circular(20),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF111827) : Colors.white.withOpacity(0.7),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isSelected ? const Color(0xFF111827) : Colors.white,
                                width: 1.5,
                              ),
                              boxShadow: isSelected
                                  ? [BoxShadow(color: const Color(0xFF111827).withOpacity(0.2), blurRadius: 12, offset: const Offset(0, 4))]
                                  : [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (v.votacionPopular) Icon(Icons.people_rounded, size: 16, color: isSelected ? Colors.white : const Color(0xFF6B7280)),
                                if (v.votacionPopular && v.votacionExperta) const SizedBox(width: 6),
                                if (v.votacionExperta) Icon(Icons.gavel_rounded, size: 16, color: isSelected ? Colors.white : const Color(0xFF6B7280)),
                                const SizedBox(width: 8),
                                Text(v.nombre, style: GoogleFonts.inter(fontSize: 14, fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600, color: isSelected ? Colors.white : const Color(0xFF374151))),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProjectCard(dynamic p, bool yaVotado, bool mostrarInterfaz) {
    final bool puedeVotar = _puedeVotarEnCategoriaActual();
    final String titulo = p['titulo'] ?? 'Sin título';
    final String descripcion = p['descripcion'] ?? '';
    final String? imagenUrl = p['imagenUrl'];
    final bool showComentarios = widget.estadoEvento == 'ACTIVO' || widget.estadoEvento == 'FINALIZADO' || widget.estadoEvento == 'TERMINADO';
    final bool aprobado = p['aprobado'] == true;
    final bool esOrganizador = widget.rolUsuario == 'ORGANIZADOR';

    int parsedId = 0;
    if (p['id'] is int) parsedId = p['id'];
    else if (p['id'] != null) parsedId = int.tryParse(p['id'].toString()) ?? 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.75), 
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: yaVotado
              ? const Color(0xFF10B981)
              : (esOrganizador && !aprobado ? const Color(0xFFF59E0B) : Colors.white),
          width: (yaVotado || (esOrganizador && !aprobado)) ? 2.0 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: yaVotado
                ? const Color(0xFF10B981).withOpacity(0.15)
                : (esOrganizador && !aprobado
                    ? const Color(0xFFF59E0B).withOpacity(0.12)
                    : Colors.black.withOpacity(0.04)),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ─── IMAGEN DEL PROYECTO ───────────────────────────────────────────
          Expanded(
            flex: 4,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
                  child: imagenUrl != null && imagenUrl.isNotEmpty
                      ? Image.network(imagenUrl, fit: BoxFit.cover, alignment: Alignment.topCenter, errorBuilder: (_, __, ___) => _gridImagePlaceholder())
                      : _gridImagePlaceholder(),
                ),
                if (yaVotado)
                  Positioned(
                    top: 16, right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [BoxShadow(color: const Color(0xFF10B981).withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 4))],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.check_circle_rounded, color: Colors.white, size: 14),
                          const SizedBox(width: 6),
                          Text('Votado', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                        ],
                      ),
                    ),
                  ),
                // Badge de estado para el organizador
                if (esOrganizador)
                  Positioned(
                    top: 16, left: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: aprobado ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: (aprobado ? const Color(0xFF10B981) : const Color(0xFFF59E0B)).withOpacity(0.35),
                            blurRadius: 10, offset: const Offset(0, 3),
                          )
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            aprobado ? Icons.visibility_rounded : Icons.hourglass_top_rounded,
                            color: Colors.white, size: 12,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            aprobado ? 'Aprobado' : 'Pendiente',
                            style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          
          // ─── CONTENIDO DE LA TARJETA ───────────────────────────────────────
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo, 
                    style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w800, color: const Color(0xFF111827), letterSpacing: -0.5),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  if (descripcion.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _mostrarDescripcionSheet(titulo, descripcion),
                        child: Text(
                          descripcion,
                          style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF6B7280), height: 1.5),
                          overflow: TextOverflow.fade,
                        ),
                      ),
                    ),
                  ] else
                    const Spacer(),

                  const SizedBox(height: 12),

                  // Botonera de Acción fijada siempre al fondo de la tarjeta
                  Row(
                    children: [
                      // Botón de archivos adjuntos
                      _buildBotonArchivos(p),
                      const SizedBox(width: 8),

                      if (showComentarios)
                        Tooltip(
                          message: 'Ver comentarios',
                          child: InkWell(
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => VerComentariosScreen(idProyecto: parsedId, tituloProyecto: titulo))),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE5E7EB))),
                              child: const Icon(Icons.chat_bubble_outline_rounded, size: 18, color: Color(0xFF6B7280)),
                            ),
                          ),
                        ),
                      if (showComentarios) const SizedBox(width: 12),
                      
                      if (puedeVotar)
                        Expanded(child: _buildAppleVoteButton(p, yaVotado))
                      else if (esOrganizador && !aprobado)
                        Expanded(
                          child: InkWell(
                            onTap: () => _aprobarProyecto(parsedId),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF59E0B),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [BoxShadow(color: const Color(0xFFF59E0B).withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 4))],
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.check_circle_outline_rounded, size: 16, color: Colors.white),
                                  const SizedBox(width: 8),
                                  Text('Aprobar', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
                                ],
                              ),
                            ),
                          ),
                        )
                      else if (mostrarInterfaz && _votacionSeleccionada != null)
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(16)),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.lock_rounded, color: Color(0xFF9CA3AF), size: 16),
                                const SizedBox(width: 8),
                                Text('Bloqueado', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF9CA3AF))),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _gridImagePlaceholder() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDFA), 
        border: Border(bottom: BorderSide(color: const Color(0xFF2DD4BF).withOpacity(0.1), width: 1)),
      ),
      child: const Center(
        child: Icon(Icons.rocket_launch_rounded, color: Color(0xFF2DD4BF), size: 48),
      ),
    );
  }

  // ─── BOTÓN DE DESCRIPCIÓN ─────────────────────────────────────────────────
  Widget _buildBotonDescripcion(String titulo, String descripcion) {
    return Tooltip(
      message: 'Ver descripción',
      child: InkWell(
        onTap: () => _mostrarDescripcionSheet(titulo, descripcion),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFBBF7D0)),
          ),
          child: const Icon(Icons.notes_rounded, size: 18, color: Color(0xFF10B981)),
        ),
      ),
    );
  }

  void _mostrarDescripcionSheet(String titulo, String descripcion) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.55,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: Color(0xFFF3F4FA),
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                // Handle
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 4),
                  child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(color: const Color(0xFFD1D5DB), borderRadius: BorderRadius.circular(4)),
                  ),
                ),
                // Cabecera
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: const Color(0xFFF0FDF4), borderRadius: BorderRadius.circular(14)),
                        child: const Icon(Icons.notes_rounded, color: Color(0xFF10B981), size: 20),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          titulo,
                          style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w800, color: const Color(0xFF111827)),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFE5E7EB)),
                // Texto de descripción scrollable
                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollController,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                    child: Text(
                      descripcion,
                      style: GoogleFonts.inter(fontSize: 15, color: const Color(0xFF374151), height: 1.7),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ─── BOTÓN DE ARCHIVOS ADJUNTOS ───────────────────────────────────────────
  Widget _buildBotonArchivos(dynamic p) {
    final List<dynamic> archivos = (p['archivos'] is List) ? p['archivos'] : [];
    final int count = archivos.length;

    return Tooltip(
      message: count == 0 ? 'Sin archivos adjuntos' : 'Ver archivos adjuntos',
      child: InkWell(
        onTap: count == 0 ? null : () => _mostrarArchivosSheet(context, archivos),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: count == 0 ? const Color(0xFFF3F4F6) : const Color(0xFFEEF2FF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: count == 0 ? const Color(0xFFE5E7EB) : const Color(0xFFE0E7FF),
            ),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                Icons.attach_file_rounded,
                size: 18,
                color: count == 0 ? const Color(0xFFD1D5DB) : const Color(0xFF6366F1),
              ),
              if (count > 0)
                Positioned(
                  top: -6,
                  right: -8,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: Color(0xFF6366F1),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$count',
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _mostrarArchivosSheet(BuildContext context, List<dynamic> archivos) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        minChildSize: 0.3,
        maxChildSize: 0.85,
        expand: false,
        builder: (_, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: Color(0xFFF3F4FA),
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                // Handle
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 4),
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD1D5DB),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                // Título
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF2FF),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.folder_open_rounded, color: Color(0xFF6366F1), size: 20),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Archivos adjuntos',
                            style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w800, color: const Color(0xFF111827)),
                          ),
                          Text(
                            '${archivos.length} documento${archivos.length != 1 ? 's' : ''}',
                            style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF6B7280)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFE5E7EB)),
                // Lista de archivos
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: archivos.length,
                    itemBuilder: (_, i) {
                      final archivo = archivos[i];
                      final String nombre = archivo['nombre'] ?? 'Archivo';
                      final String url = archivo['url'] ?? '';
                      final String ext = nombre.contains('.') ? nombre.split('.').last.toLowerCase() : '';

                      // Icono según extensión
                      IconData icono;
                      Color iconColor;
                      switch (ext) {
                        case 'pdf':
                          icono = Icons.picture_as_pdf_rounded; iconColor = const Color(0xFFEF4444);
                        case 'doc' || 'docx':
                          icono = Icons.description_rounded; iconColor = const Color(0xFF3B82F6);
                        case 'xls' || 'xlsx':
                          icono = Icons.table_chart_rounded; iconColor = const Color(0xFF10B981);
                        case 'ppt' || 'pptx':
                          icono = Icons.slideshow_rounded; iconColor = const Color(0xFFF97316);
                        case 'zip' || 'rar':
                          icono = Icons.folder_zip_rounded; iconColor = const Color(0xFFF59E0B);
                        case 'jpg' || 'jpeg' || 'png' || 'gif' || 'webp':
                          icono = Icons.image_rounded; iconColor = const Color(0xFF8B5CF6);
                        case 'mp4' || 'mov' || 'avi':
                          icono = Icons.videocam_rounded; iconColor = const Color(0xFFEC4899);
                        default:
                          icono = Icons.insert_drive_file_rounded; iconColor = const Color(0xFF6366F1);
                      }

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          onTap: () async {
                            if (url.isEmpty) return;
                            // Añadimos ?download=nombre para que Supabase sirva el archivo
                            // como descarga directa en lugar de intentar renderizarlo en el navegador
                            final downloadUrl = url.contains('?')
                                ? '$url&download=${Uri.encodeComponent(nombre)}'
                                : '$url?download=${Uri.encodeComponent(nombre)}';
                            final uri = Uri.parse(downloadUrl);
                            if (await canLaunchUrl(uri)) {
                              await launchUrl(uri, mode: LaunchMode.externalApplication);
                            }
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFE5E7EB)),
                              boxShadow: [
                                BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2)),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: iconColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(icono, color: iconColor, size: 20),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        nombre,
                                        style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF111827)),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        ext.isNotEmpty ? ext.toUpperCase() : 'Archivo',
                                        style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF9CA3AF), fontWeight: FontWeight.w500),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF6366F1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.download_rounded, size: 14, color: Colors.white),
                                      const SizedBox(width: 4),
                                      Text('Abrir', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAppleVoteButton(dynamic p, bool yaVotado) {
    final int idUsuario = SessionManager.idUsuario ?? -1;
    final List<dynamic> participantes = (p['participantes'] is List) ? p['participantes'] : [];
    final bool esSuPropio = participantes.any((part) {
      if (part is Map) return part['idUsuario']?.toString() == idUsuario.toString() || part['id']?.toString() == idUsuario.toString();
      return part?.toString() == idUsuario.toString();
    });
    final bool bloqueadoPorAutovoto = esSuPropio && !_permiteAutovoto;
    final bool esPausada = _votacionSeleccionada?.estado == 'PAUSADA';
    final bool todosVotosGastados = _votacionSeleccionada?.tipoMecanica == 'RANKING' && _proyectosVotadosIds.length >= 3;
    final bool botonDeshabilitado = bloqueadoPorAutovoto || yaVotado || esPausada || todosVotosGastados;

    Color btnBgColor;
    Color btnTextColor;
    IconData btnIcon;
    String btnLabel;

    if (esPausada) {
      btnBgColor = const Color(0xFFFFFBEB); btnTextColor = const Color(0xFFD97706); btnIcon = Icons.pause_circle_outline_rounded; btnLabel = 'Pausa';
    } else if (yaVotado) {
      btnBgColor = const Color(0xFFECFDF5); btnTextColor = const Color(0xFF10B981); btnIcon = Icons.check_circle_rounded; btnLabel = 'Ver Voto';
    } else if (bloqueadoPorAutovoto || todosVotosGastados) {
      btnBgColor = const Color(0xFFF3F4F6); btnTextColor = const Color(0xFF9CA3AF); btnIcon = Icons.lock_rounded; btnLabel = 'Limitado';
    } else {
      btnBgColor = const Color(0xFF111827); btnTextColor = Colors.white; btnIcon = Icons.how_to_vote_rounded; btnLabel = 'Votar Ahora'; 
    }

    return InkWell(
      onTap: botonDeshabilitado ? null : () {
        int parsedId = 0;
        if (p['id'] is int) parsedId = p['id'];
        else if (p['id'] != null) parsedId = int.tryParse(p['id'].toString()) ?? 0;
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => PanelEvaluacionScreen(idProyecto: parsedId, idEvento: widget.idEvento, idVotacion: _votacionSeleccionada!.id, tituloProyecto: p['titulo'] ?? 'Sin título', descripcionProyecto: p['descripcion'] ?? '', imagenUrl: p['imagenUrl'] as String?, archivos: (p['archivos'] is List) ? p['archivos'] : []),
        )).then((_) { _cargarProyectosVotados(); _cargarVotaciones(); });
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: btnBgColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: (!botonDeshabilitado && btnBgColor == const Color(0xFF111827))
              ? [BoxShadow(color: const Color(0xFF111827).withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(btnIcon, size: 16, color: btnTextColor),
            const SizedBox(width: 8),
            Text(btnLabel, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: btnTextColor)),
          ],
        ),
      ),
    );
  }
}