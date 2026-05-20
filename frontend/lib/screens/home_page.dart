import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'edit_event_screen.dart';
import 'proyectos_evento_screen.dart';
import '../services/session_manager.dart';
import '../widgets/modal_crear_evento.dart';
import '../services/evento_service.dart';
import '../services/proyecto_service.dart';
import '../models/EventoDTO.dart';
import '../models/VotacionDTO.dart';
import '../models/RankingDTO.dart';
import '../services/RankingService.dart';
import 'RankingScreen.dart';
import 'RegistrarProyectoScreen.dart';
import 'profile_screen.dart';
import 'panel_progreso_screen.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _eventoService = EventoService();
  final _rankingService = RankingService();
  final _proyectoService = ProyectoService();
  final TextEditingController _searchController = TextEditingController();
  late Future<List<EventoDTO>> _futureEventos;

  // Estado de la pestaña activa (0: Mis Eventos, 1: Disponibles)
  int _activeTab = 0;

  // Ranking state
  final Map<int, List<VotacionDTO>?> _votacionesPorEvento = {};
  final Map<int, int?> _selectedVotacionId = {};
  final Map<int, String> _selectedTipoRanking = {};
  final Map<String, Future<List<RankingDTO>>?> _rankingFutures = {};

  // Projects state (always visible, no toggle)
  final Map<int, List<dynamic>?> _proyectosPorEvento = {};
  final Set<int> _proyectosLoadingStarted = {};
  final Set<int> _rankingLoadingStarted = {};

  // Invitaciones: IDs de eventos ya vistos/gestionados
  final Set<int> _acknowledgedInvitaciones = {};

  @override
  void initState() {
    super.initState();
    _futureEventos = _eventoService.obtenerTodos();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ─── Ranking helpers ───────────────────────────────────────────────────────

  Future<void> _cargarVotacionesRanking(int idEvento) async {
    if (_votacionesPorEvento[idEvento] != null) return;
    try {
      final votaciones = await _rankingService.obtenerVotacionesPorEvento(idEvento);
      if (!mounted) return;
      setState(() {
        _votacionesPorEvento[idEvento] = votaciones;
        if (votaciones.isNotEmpty) {
          final first = votaciones.first;
          _selectedVotacionId[idEvento] = first.id;
          _selectedTipoRanking[idEvento] = first.votacionPopular ? 'POPULAR' : 'EXPERTA';
          _ensureRankingFuture(idEvento, first.id, _selectedTipoRanking[idEvento]!);
        }
      });
    } catch (_) {
      if (mounted) setState(() => _votacionesPorEvento[idEvento] = []);
    }
  }

  void _ensureRankingFuture(int idEvento, int idVotacion, String tipo) {
    final key = '${idEvento}_${idVotacion}_$tipo';
    if (!_rankingFutures.containsKey(key)) {
      _rankingFutures[key] = _rankingService.obtenerRanking(idVotacion, tipo);
    }
  }

  Future<void> _cargarProyectos(int idEvento) async {
    if (_proyectosPorEvento[idEvento] != null) return;
    try {
      final proyectos = await _proyectoService.obtenerProyectosPorEvento(idEvento);
      if (!mounted) return;
      setState(() => _proyectosPorEvento[idEvento] = proyectos);
    } catch (_) {
      if (mounted) setState(() => _proyectosPorEvento[idEvento] = []);
    }
  }

  // ─── Build Principal Rediseñado (Web Responsive) ───────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4FA),
      body: Stack(
        children: [
          // Fondo Dinámico Apple Style
          _buildDynamicBackground(),

          // Capa de Contenido
          SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Barra de Navegación Lateral Estilo macOS
                _buildSidebar(),

                // Espacio del Dashboard Central + Derecho
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 24.0, top: 24.0, bottom: 24.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Columna de Contenido Principal (Dashboard & Eventos)
                        Expanded(
                          flex: 7,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildHeaderSection(),
                              const SizedBox(height: 24),
                              Expanded(
                                child: FutureBuilder<List<EventoDTO>>(
                                  future: _futureEventos,
                                  builder: (context, snapshot) {
                                    if (snapshot.hasError) {
                                      return _buildErrorState(snapshot.error);
                                    }
                                    if (!snapshot.hasData) {
                                      return _buildLoadingState();
                                    }
                                    return _buildDashboardContent(snapshot.data!);
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 24),

                        // Columna Lateral Derecha (Perfil Rápido y Notificaciones)
                        Expanded(
                          flex: 3,
                          child: _buildRightPanel(),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Componentes de la UI Refinados ────────────────────────────────────────

  Widget _buildDynamicBackground() {
    return Stack(
      children: [
        // Orbe Turquesa (Izquierda/Arriba)
        Positioned(
          top: -150, left: -100,
          child: Container(
            width: 650, height: 650,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF2DD4BF).withOpacity(0.18),
            ),
          ),
        ),
        // Orbe Rosa/Magenta (Derecha/Abajo)
        Positioned(
          bottom: -100, right: -50,
          child: Container(
            width: 550, height: 550,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFEC4899).withOpacity(0.15),
            ),
          ),
        ),
        // Orbe de apoyo (Morado suave para la transición en el medio)
        Positioned(
          top: 250, right: 300,
          child: Container(
            width: 320, height: 320,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF8B5CF6).withOpacity(0.08),
            ),
          ),
        ),
        // Capa de desenfoque masivo (Frosted Glass base)
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
          child: Container(color: Colors.transparent),
        ),
      ],
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 96,
      margin: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.5),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withOpacity(0.8), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2DD4BF).withOpacity(0.04),
            blurRadius: 30, offset: const Offset(0, 10),
          )
        ],
      ),
      child: Column(
        children: [
          const SizedBox(height: 28),
          // Isotipo del App (Turquesa a Rosa)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2DD4BF), Color(0xFFEC4899)],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.how_to_vote_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 40),
          
          // Opciones con utilidad real
          _buildSidebarItem(Icons.dashboard_rounded, true, tooltip: 'Dashboard'),
          _buildSidebarItem(Icons.leaderboard_rounded, false, tooltip: 'Rankings Provisionales',
            onTap: () => Navigator.push(context, PageRouteBuilder(
              pageBuilder: (_, __, ___) => const RankingScreen(),
              transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
              transitionDuration: const Duration(milliseconds: 180),
              reverseTransitionDuration: const Duration(milliseconds: 180),
            ))),
          _buildSidebarItem(Icons.notifications_rounded, false, tooltip: 'Notificaciones'),
          
          const Spacer(),
          
          // Cerrar Sesión
          _buildSidebarItem(Icons.logout_rounded, false, tooltip: 'Cerrar Sesión', iconColor: const Color(0xFFEF4444)),
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  Widget _buildSidebarItem(IconData icon, bool isActive, {required String tooltip, Color? iconColor, VoidCallback? onTap}) {
    return Tooltip(
      message: tooltip,
      preferBelow: false,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(12),
        decoration: isActive 
            ? BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))
                ]
              )
            : null,
        child: Icon(
          icon,
          color: isActive
              ? const Color(0xFF111827)
              : (iconColor ?? const Color(0xFF9CA3AF)),
          size: 24
        ),
        ),
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dashboard', 
              style: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w800, color: const Color(0xFF111827))
            ),
            const SizedBox(height: 4),
            Text(
              '¡Qué bueno verte, ${SessionManager.nombre ?? 'Usuario'}!', 
              style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF6B7280))
            ),
          ],
        ),
        Row(
          children: [
            // Input de búsqueda
            Container(
              width: 280,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.6),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.8), width: 1.5),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() {}),
                style: GoogleFonts.inter(fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Buscar eventos...',
                  hintStyle: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF9CA3AF)),
                  prefixIcon: const Icon(Icons.search_rounded, size: 18, color: Color(0xFF9CA3AF)),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 11),
                ),
              ),
            ),
            const SizedBox(width: 16),
            // Botón Crear Evento
            ElevatedButton.icon(
              onPressed: _mostrarDialogoCrearEvento,
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Nuevo Evento'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF111827),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                elevation: 0,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDashboardContent(List<EventoDTO> todos) {
    final searchText = _searchController.text.toLowerCase();

    final misEventos = todos.where((e) {
      final rol = (e.rolUsuario ?? 'NO_INSCRITO').toUpperCase();
      return rol != 'NO_INSCRITO' && e.nombre.toLowerCase().contains(searchText);
    }).toList();

    final disponibles = todos.where((e) {
      final rol = (e.rolUsuario ?? 'NO_INSCRITO').toUpperCase();
      return rol == 'NO_INSCRITO' && e.nombre.toLowerCase().contains(searchText);
    }).toList();

    // Determinar la lista según la pestaña activa
    final listToShow = _activeTab == 0 ? misEventos : disponibles;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner de estadísticas con Glassmorphism refinado
          _buildGlassStatsCard(misEventos, disponibles),
          const SizedBox(height: 32),
          
          // Pestañas segmentadas superiores
          Row(
            children: [
              _buildTabButton('Mis Eventos', _activeTab == 0, () => setState(() => _activeTab = 0), misEventos.length),
              const SizedBox(width: 12),
              _buildTabButton('Explorar Disponibles', _activeTab == 1, () => setState(() => _activeTab = 1), disponibles.length),
            ],
          ),
          const SizedBox(height: 24),

          // Grid Inteligente para Web Desktop
          if (listToShow.isEmpty)
            _buildEmptySection(
              searchText.isNotEmpty ? 'Sin resultados para la búsqueda' : 'No hay eventos en esta sección',
              Icons.search_off_rounded,
            )
          else if (_activeTab == 1)
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: listToShow.length,
              itemBuilder: (context, index) => _buildDisponibleListItem(listToShow[index]),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 20,
                mainAxisSpacing: 20,
                childAspectRatio: 1.35,
              ),
              itemCount: listToShow.length,
              itemBuilder: (context, index) {
                return _buildGlassEventCard(listToShow[index]);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildGlassStatsCard(List<EventoDTO> misEventos, List<EventoDTO> disponibles) {
    final activos = misEventos.where((e) => e.estado == 'ACTIVO').length;
    final organizados = misEventos.where((e) => (e.rolUsuario ?? '').toUpperCase() == 'ORGANIZADOR').length;

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.55),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withOpacity(0.06),
            blurRadius: 35, offset: const Offset(0, 10),
          )
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem('Mis Eventos', '${misEventos.length}', Icons.bookmark_rounded, const Color(0xFF2DD4BF)),
          _buildVerticalDivider(),
          _buildStatItem('Activos', '$activos', Icons.radio_button_checked_rounded, const Color(0xFF059669)),
          _buildVerticalDivider(),
          _buildStatItem('Organizando', '$organizados', Icons.manage_accounts_rounded, const Color(0xFF8B5CF6)),
          _buildVerticalDivider(),
          _buildStatItem('Disponibles', '${disponibles.length}', Icons.explore_rounded, const Color(0xFFEC4899)),
        ],
      ),
    );
  }

  Widget _buildStatItem(String title, String count, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: color.withOpacity(0.08), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(count, style: GoogleFonts.inter(fontSize: 26, fontWeight: FontWeight.w800, color: const Color(0xFF111827))),
            Text(title, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: const Color(0xFF6B7280))),
          ],
        )
      ],
    );
  }

  Widget _buildVerticalDivider() {
    return Container(height: 40, width: 1, color: const Color(0xFFE5E7EB));
  }

  Widget _buildTabButton(String label, bool isActive, VoidCallback onTap, int count) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isActive ? [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)] : null,
        ),
        child: Row(
          children: [
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 14, 
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive ? const Color(0xFF111827) : const Color(0xFF6B7280)
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isActive ? const Color(0xFF111827).withOpacity(0.05) : const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: isActive ? const Color(0xFF111827) : const Color(0xFF6B7280)),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildGlassEventCard(EventoDTO evento) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.75),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 15, offset: const Offset(0, 4))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: _buildCompactEventCard(evento),
      ),
    );
  }

  Widget _buildDisponibleListItem(EventoDTO evento) {
    Color statusColor;
    String statusLabel;
    switch (evento.estado) {
      case 'ACTIVO': statusColor = const Color(0xFF059669); statusLabel = 'Activo'; break;
      case 'FINALIZADO':
      case 'TERMINADO': statusColor = const Color(0xFFEF4444); statusLabel = 'Finalizado'; break;
      default: statusColor = const Color(0xFF7C3AED); statusLabel = 'Creado';
    }
    final bool puedeUnirse = evento.estado == 'CREADO' || evento.estado == null;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.75),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8)],
      ),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                evento.nombre.isNotEmpty ? evento.nombre[0].toUpperCase() : '?',
                style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w800, color: statusColor),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(evento.nombre, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF111827)), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(100)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 5, height: 5, decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    Text(statusLabel, style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w600, color: statusColor)),
                  ]),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (puedeUnirse) ...[
            GestureDetector(
              onTap: () => _inscribirseComoPublico(context, evento.id),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0xFF059669).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF059669).withOpacity(0.3)),
                ),
                child: Text('Unirse', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: const Color(0xFF059669))),
              ),
            ),
            const SizedBox(width: 7),
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RegistrarProyectoScreen(idEvento: evento.id, nombreEvento: evento.nombre)))
                  .then((_) => setState(() => _futureEventos = _eventoService.obtenerTodos())),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0xFFEC4899).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFEC4899).withOpacity(0.3)),
                ),
                child: Text('Registrar', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: const Color(0xFFEC4899))),
              ),
            ),
          ] else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(10)),
              child: Text('Cerrado', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF9CA3AF))),
            ),
        ],
      ),
    );
  }

  // ─── Panel Lateral Derecho: Perfil + Invitaciones ─────────────────────────
  Widget _buildRightPanel() {
    return FutureBuilder<List<EventoDTO>>(
      future: _futureEventos,
      builder: (context, snapshot) {
        final todos = snapshot.data ?? [];
        final invitaciones = todos.where((e) {
          final rol = (e.rolUsuario ?? '').toUpperCase();
          return (rol == 'JURADO' || rol == 'PARTICIPANTE') &&
              !_acknowledgedInvitaciones.contains(e.id);
        }).toList();

        return Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.55),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white, width: 1.5),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Perfil
              InkWell(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())).then((_) => setState(() {})),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(4.0),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: const Color(0xFFECFDF5),
                        backgroundImage: SessionManager.avatarUrl != null && SessionManager.avatarUrl!.isNotEmpty
                            ? NetworkImage(SessionManager.avatarUrl!)
                            : const NetworkImage('https://ui-avatars.com/api/?name=User&background=2DD4BF&color=fff'),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(SessionManager.nombre ?? 'Usuario', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: const Color(0xFF111827))),
                            Text('Ver mi perfil', style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF6B7280))),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF9CA3AF)),
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Divider(color: Color(0xFFE5E7EB), height: 1),
              ),

              // Cabecera de notificaciones con badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text('Notificaciones', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800, color: const Color(0xFF111827))),
                      if (invitaciones.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFF6366F1), Color(0xFFEC4899)]),
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: Text('${invitaciones.length}', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
                        ),
                      ],
                    ],
                  ),
                  const Icon(Icons.notifications_rounded, size: 18, color: Color(0xFF9CA3AF)),
                ],
              ),
              const SizedBox(height: 16),

              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Invitaciones reales
                      if (invitaciones.isNotEmpty) ...[
                        Text('Invitaciones', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF6366F1))),
                        const SizedBox(height: 10),
                        ...invitaciones.map((e) => _buildInvitacionCard(e)),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Divider(color: Color(0xFFE5E7EB), height: 1),
                        ),
                      ],

                      // Tips estáticos
                      if (todos.any((e) => e.estado == 'ACTIVO' && (e.rolUsuario ?? '').toUpperCase() != 'ORGANIZADOR' && (e.rolUsuario ?? '').toUpperCase() != 'NO_INSCRITO'))
                        _buildNotificationItem(
                          icon: Icons.timer_rounded,
                          color: const Color(0xFFF59E0B),
                          title: 'Votaciones activas',
                          subtitle: 'Tienes eventos con votaciones abiertas. ¡Emite tu voto antes de que cierren!',
                          time: 'Hoy',
                        ),
                      if (invitaciones.isEmpty && todos.where((e) => (e.rolUsuario ?? '').toUpperCase() == 'JURADO').isEmpty)
                        _buildNotificationItem(
                          icon: Icons.explore_rounded,
                          color: const Color(0xFFEC4899),
                          title: 'Descubre eventos',
                          subtitle: 'Explora la pestaña Disponibles para unirte a nuevos eventos.',
                          time: '',
                        ),
                      _buildNotificationItem(
                        icon: Icons.rocket_launch_rounded,
                        color: const Color(0xFF2DD4BF),
                        title: 'Registra tu proyecto',
                        subtitle: 'En eventos activos puedes inscribir tu proyecto para competir.',
                        time: '',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInvitacionCard(EventoDTO evento) {
    final rol = (evento.rolUsuario ?? '').toUpperCase();
    final bool isJurado = rol == 'JURADO';
    final Color rolColor = isJurado ? const Color(0xFFD97706) : const Color(0xFF6366F1);
    final String rolLabel = isJurado ? 'Jurado' : 'Participante';
    final IconData rolIcon = isJurado ? Icons.gavel_rounded : Icons.person_rounded;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(color: rolColor.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: Icon(rolIcon, color: rolColor, size: 15),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(evento.nombre, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF111827)), maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(rolLabel, style: GoogleFonts.inter(fontSize: 11, color: rolColor, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {
              setState(() {
                _acknowledgedInvitaciones.add(evento.id);
                _futureEventos = _eventoService.obtenerTodos();
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF111827),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('Aceptar', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: () => setState(() => _acknowledgedInvitaciones.add(evento.id)),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('Ignorar', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF6B7280))),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationItem({required IconData icon, required Color color, required String title, required String subtitle, required String time}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(title, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF111827))),
                    Text(time, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500, color: const Color(0xFF9CA3AF))),
                  ],
                ),
                const SizedBox(height: 4),
                Text(subtitle, style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF6B7280), height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Empty & Loading States ────────────────────────────────────────────────

  Widget _buildEmptySection(String message, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.4),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 36, color: const Color(0xFFD1D5DB)),
          const SizedBox(height: 12),
          Text(message, style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF9CA3AF)), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: Color(0xFF2DD4BF), strokeWidth: 2),
          const SizedBox(height: 16),
          Text('Cargando eventos...', style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF6B7280))),
        ],
      ),
    );
  }

  Widget _buildErrorState(Object? error) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(14)),
              child: const Icon(Icons.wifi_off_rounded, color: Color(0xFFEF4444), size: 32),
            ),
            const SizedBox(height: 16),
            Text('No se pudo cargar los eventos', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600, color: const Color(0xFF111827))),
            const SizedBox(height: 6),
            Text('$error', style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF6B7280)), textAlign: TextAlign.center),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => setState(() {
                _futureEventos = _eventoService.obtenerTodos();
              }),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Compact event card ───────────────────────────────────────────────────

  Widget _buildCompactEventCard(EventoDTO evento) {
    final String rol = (evento.rolUsuario ?? 'NO_INSCRITO').toUpperCase();

    Color statusColor;
    Color statusBg;
    String statusLabel;
    switch (evento.estado) {
      case 'ACTIVO':
        statusColor = const Color(0xFF059669);
        statusBg = const Color(0xFFECFDF5);
        statusLabel = 'Activo';
        break;
      case 'FINALIZADO':
      case 'TERMINADO':
        statusColor = const Color(0xFFEF4444);
        statusBg = const Color(0xFFFEF2F2);
        statusLabel = 'Finalizado';
        break;
      default:
        statusColor = const Color(0xFF7C3AED);
        statusBg = const Color(0xFFF5F3FF);
        statusLabel = 'Creado';
    }

    Color rolColor;
    Color rolBg;
    switch (rol) {
      case 'ORGANIZADOR':
        rolColor = const Color(0xFF6366F1); rolBg = const Color(0xFFEEF2FF); break;
      case 'JURADO':
        rolColor = const Color(0xFFD97706); rolBg = const Color(0xFFFFFBEB); break;
      case 'PARTICIPANTE':
        rolColor = const Color(0xFF2DD4BF); rolBg = const Color(0xFFF0FDFA); break;
      case 'PUBLICO':
        rolColor = const Color(0xFF0EA5E9); rolBg = const Color(0xFFEFF6FF); break;
      default:
        rolColor = const Color(0xFF6B7280); rolBg = const Color(0xFFF3F4F6);
    }

    final acciones = _buildAccionesPorRol(evento, context);
    final bool mostrarProyectos = rol != 'NO_INSCRITO';
    final bool esTerminado = evento.estado == 'FINALIZADO' || evento.estado == 'TERMINADO';

    // Auto-cargar una sola vez por evento
    if (mostrarProyectos && !esTerminado && !_proyectosLoadingStarted.contains(evento.id)) {
      _proyectosLoadingStarted.add(evento.id);
      Future.microtask(() { if (mounted) _cargarProyectos(evento.id); });
    }
    if (mostrarProyectos && esTerminado && !_rankingLoadingStarted.contains(evento.id)) {
      _rankingLoadingStarted.add(evento.id);
      Future.microtask(() { if (mounted) _cargarVotacionesRanking(evento.id); });
    }

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [statusColor.withOpacity(0.2), statusColor.withOpacity(0.05)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: statusColor.withOpacity(0.2)),
                ),
                child: Center(
                  child: Text(
                    evento.nombre.isNotEmpty ? evento.nombre[0].toUpperCase() : '?',
                    style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800, color: statusColor),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      evento.nombre,
                      style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF111827)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(100)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(width: 5, height: 5, decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle)),
                              const SizedBox(width: 3),
                              Text(statusLabel, style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w600, color: statusColor)),
                            ],
                          ),
                        ),
                        if (rol != 'NO_INSCRITO') ...[
                          const SizedBox(width: 5),
                          Container(
                            constraints: const BoxConstraints(maxWidth: 86),
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(color: rolBg, borderRadius: BorderRadius.circular(100)),
                            child: Text(rol, style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w600, color: rolColor), overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              // Pills Admin + Progreso para ORGANIZADOR
              if (rol == 'ORGANIZADOR')
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EditEventScreen(idEvento: evento.id)))
                          .then((_) => setState(() => _futureEventos = _eventoService.obtenerTodos())),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF6366F1), Color(0xFF818CF8)]),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [BoxShadow(color: const Color(0xFF6366F1).withOpacity(0.3), blurRadius: 6, offset: const Offset(0, 2))],
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.edit_rounded, color: Colors.white, size: 11),
                          const SizedBox(width: 4),
                          Text('Admin', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white)),
                        ]),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PanelProgresoScreen(idEvento: evento.id, nombreEvento: evento.nombre))),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF8B5CF6).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF8B5CF6).withOpacity(0.3)),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.bar_chart_rounded, color: Color(0xFF8B5CF6), size: 11),
                          const SizedBox(width: 4),
                          Text('Progreso', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF8B5CF6))),
                        ]),
                      ),
                    ),
                  ],
                ),
            ],
          ),

          if (acciones.isNotEmpty) ...[
            const Padding(padding: EdgeInsets.symmetric(vertical: 7), child: Divider(color: Color(0xFFE5E7EB), height: 1)),
            Wrap(spacing: 6, runSpacing: 6, children: acciones),
          ],

          if (mostrarProyectos)
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.max,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(padding: EdgeInsets.symmetric(vertical: 7), child: Divider(color: Color(0xFFE5E7EB), height: 1)),
                  if (esTerminado)
                    _buildRankingPanel(evento)
                  else
                    Expanded(child: _buildProyectosPanel(evento)),
                ],
              ),
            )
          else
            const Spacer(),
        ],
      ),
    );
  }

  // ─── Ranking panel ─────────────────────────────────────────────────────────

  Widget _buildRankingPanel(EventoDTO evento) {
    final votaciones = _votacionesPorEvento[evento.id];

    if (votaciones == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFD97706))),
        ),
      );
    }

    if (votaciones.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text('Sin votaciones para este evento', style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF9CA3AF))),
      );
    }

    final int? selectedId = _selectedVotacionId[evento.id];
    final VotacionDTO selectedVotacion = votaciones.firstWhere((v) => v.id == selectedId, orElse: () => votaciones.first);
    final String tipo = _selectedTipoRanking[evento.id] ?? 'POPULAR';
    final String rankingKey = '${evento.id}_${selectedVotacion.id}_$tipo';
    final Future<List<RankingDTO>>? future = _rankingFutures[rankingKey];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Rankings', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF374151))),
            GestureDetector(
              onTap: () => Navigator.push(context, PageRouteBuilder(
                pageBuilder: (_, __, ___) => RankingScreen(idEvento: evento.id, nombreEvento: evento.nombre),
                transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
                transitionDuration: const Duration(milliseconds: 180),
                reverseTransitionDuration: const Duration(milliseconds: 180),
              )),
              child: Text('Ver completo →', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFFD97706))),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: votaciones.map((v) {
              final isSelected = v.id == (selectedId ?? votaciones.first.id);
              return GestureDetector(
                onTap: () {
                  final nuevoTipo = v.votacionPopular ? 'POPULAR' : 'EXPERTA';
                  setState(() {
                    _selectedVotacionId[evento.id] = v.id;
                    _selectedTipoRanking[evento.id] = nuevoTipo;
                    _ensureRankingFuture(evento.id, v.id, nuevoTipo);
                  });
                },
                child: Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFD97706) : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(v.nombre, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: isSelected ? Colors.white : const Color(0xFF6B7280))),
                ),
              );
            }).toList(),
          ),
        ),
        if (future != null)
          FutureBuilder<List<RankingDTO>>(
            future: future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: Padding(padding: EdgeInsets.all(8), child: SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 1.5, color: Color(0xFFD97706)))));
              }
              if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
                return Padding(padding: const EdgeInsets.only(top: 6), child: Text('Sin datos disponibles', style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF9CA3AF))));
              }

              final entries = snapshot.data!.take(3).toList();
              return Column(
                children: List.generate(entries.length, (i) {
                  final entry = entries[i];
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      children: [
                        Text('${i + 1}. ', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700)),
                        Expanded(child: Text(entry.tituloProyecto, style: GoogleFonts.inter(fontSize: 12), overflow: TextOverflow.ellipsis)),
                        Text(entry.puntuacionTotal.toStringAsFixed(1), style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: const Color(0xFFD97706))),
                      ],
                    ),
                  );
                }),
              );
            },
          )
      ],
    );
  }

  // ─── Projects panel ────────────────────────────────────────────────────────

  Widget _buildProyectosPanel(EventoDTO evento) {
    final proyectos = _proyectosPorEvento[evento.id];
    final String rol = (evento.rolUsuario ?? 'NO_INSCRITO').toUpperCase();
    final bool esInscrito = rol != 'ORGANIZADOR' && rol != 'NO_INSCRITO';

    bool puedeVotar = false;
    bool votacionTerminada = false;
    if (esInscrito) {
      if (evento.fechaInicioVotacion != null && evento.fechaFinVotacion != null) {
        final ahora = DateTime.now();
        final activa = ahora.isAfter(evento.fechaInicioVotacion!) && ahora.isBefore(evento.fechaFinVotacion!);
        puedeVotar = (rol != 'PUBLICO') || activa;
        votacionTerminada = ahora.isAfter(evento.fechaFinVotacion!);
      } else {
        // sin fechas: jurado/participante pueden votar siempre mientras evento no esté terminado
        puedeVotar = rol != 'PUBLICO' && (evento.estado != 'FINALIZADO' && evento.estado != 'TERMINADO');
        votacionTerminada = evento.estado == 'FINALIZADO' || evento.estado == 'TERMINADO';
      }
    }

    if (proyectos == null) {
      return const Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2DD4BF))));
    }

    return Column(
      mainAxisSize: MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Proyectos (${proyectos.length})', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF374151))),
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProyectosEventoScreen(idEvento: evento.id, nombreEvento: evento.nombre, estadoEvento: evento.estado ?? 'CREADO', rolUsuario: rol))),
              child: Text('Ver todos →', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF2DD4BF))),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (proyectos.isEmpty)
          Text('Sin proyectos registrados', style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF9CA3AF)))
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: proyectos.map((p) => _buildProyectoMiniCard(p, evento)).toList(),
            ),
          ),
        const Spacer(),
        if (esInscrito) ...[
          const SizedBox(height: 8),
          if (puedeVotar)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProyectosEventoScreen(idEvento: evento.id, nombreEvento: evento.nombre, estadoEvento: evento.estado ?? 'CREADO', rolUsuario: rol))),
                icon: const Icon(Icons.how_to_vote_rounded, size: 14),
                label: const Text('Ir a Votar'),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF059669), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), elevation: 0),
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock_rounded, size: 13, color: Color(0xFFEF4444)),
                  const SizedBox(width: 6),
                  Text(
                    votacionTerminada ? 'Votación finalizada' : 'Votación no disponible',
                    style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFFEF4444)),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildProyectoMiniCard(dynamic proyecto, EventoDTO evento) {
    final String titulo = proyecto['titulo'] ?? 'Sin título';
    final String? imagenUrl = proyecto['imagenUrl'];
    final String rol = (evento.rolUsuario ?? 'NO_INSCRITO').toUpperCase();

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProyectosEventoScreen(idEvento: evento.id, nombreEvento: evento.nombre, estadoEvento: evento.estado ?? 'CREADO', rolUsuario: rol))),
      child: Container(
        width: 120,
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE5E7EB))),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              imagenUrl != null && imagenUrl.isNotEmpty
                  ? Image.network(imagenUrl, height: 64, width: 120, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _projectImagePlaceholder())
                  : _projectImagePlaceholder(),
              Padding(
                padding: const EdgeInsets.all(6.0),
                child: Text(titulo, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _projectImagePlaceholder() {
    return Container(
      height: 64, width: 120,
      color: const Color(0xFFF0FDFA),
      child: const Center(child: Icon(Icons.rocket_launch_rounded, color: Color(0xFF2DD4BF), size: 20)),
    );
  }

  // ─── Action button helpers ─────────────────────────────────────────────────

  Widget _actionBtn({required IconData icon, required Color color, required String tooltip, VoidCallback? onPressed}) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 16),
        ),
      ),
    );
  }

  Widget _lockedIndicator(String tooltip) {
    return Tooltip(
      message: tooltip,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(10)),
        child: const Icon(Icons.lock_outline_rounded, color: Color(0xFF9CA3AF), size: 16),
      ),
    );
  }

  List<Widget> _buildAccionesPorRol(EventoDTO evento, BuildContext context) {
    final String rol = (evento.rolUsuario ?? 'NO_INSCRITO').toUpperCase();
    List<Widget> acciones = [];

    if (rol == 'NO_INSCRITO') {
      if (evento.estado == 'CREADO' || evento.estado == null) {
        acciones.add(_actionBtn(
          icon: Icons.person_add_rounded, color: const Color(0xFF059669), tooltip: 'Unirse al Evento',
          onPressed: () => _inscribirseComoPublico(context, evento.id),
        ));
        acciones.add(_actionBtn(
          icon: Icons.add_box_rounded, color: const Color(0xFFEC4899), tooltip: 'Registrar Proyecto',
          onPressed: () {
            Navigator.push(context, MaterialPageRoute(builder: (context) => RegistrarProyectoScreen(idEvento: evento.id, nombreEvento: evento.nombre)))
            .then((_) => setState(() => _futureEventos = _eventoService.obtenerTodos()));
          },
        ));
      } else {
        acciones.add(_lockedIndicator('Inscripciones cerradas'));
      }
    }

    if (rol == 'ORGANIZADOR') {
      if (evento.estado == 'CREADO' || evento.estado == null) {
        acciones.add(_actionBtn(
          icon: Icons.delete_rounded, color: const Color(0xFFEF4444), tooltip: 'Eliminar Evento',
          onPressed: () => _confirmarBorrado(context, evento.id),
        ));
      }
    }

    if (rol == 'PARTICIPANTE' && evento.estado == 'CREADO') {
      acciones.add(_actionBtn(
        icon: Icons.add_box_rounded, color: const Color(0xFFEC4899), tooltip: 'Registrar Otro Proyecto',
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RegistrarProyectoScreen(idEvento: evento.id, nombreEvento: evento.nombre))),
      ));
    }

    return acciones;
  }

  // ─── Dialog / actions ──────────────────────────────────────────────────────

  void _mostrarDialogoCrearEvento() {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.3),
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: const ModalCrearEvento(),
      ),
    ).then((_) {
      setState(() => _futureEventos = _eventoService.obtenerTodos());
    });
  }

  void _inscribirseComoPublico(BuildContext context, int idEvento) async {
    try {
      await _eventoService.unirseEvento(idEvento);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Te has unido al evento con éxito!'), backgroundColor: Color(0xFF059669)),
        );
        setState(() => _futureEventos = _eventoService.obtenerTodos());
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al inscribirse: $e'), backgroundColor: const Color(0xFFEF4444)),
        );
      }
    }
  }

  void _confirmarBorrado(BuildContext context, int id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Eliminar evento', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
        content: Text('Esta acción es permanente y no se puede deshacer.', style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF6B7280))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white),
            onPressed: () async {
              final scaffoldMessenger = ScaffoldMessenger.of(context);
              Navigator.pop(ctx);
              try {
                await _eventoService.eliminarEvento(id);
                setState(() => _futureEventos = _eventoService.obtenerTodos());
                scaffoldMessenger.showSnackBar(const SnackBar(content: Text('Evento eliminado exitosamente')));
              } catch (e) {
                scaffoldMessenger.showSnackBar(SnackBar(content: Text('Error al eliminar: $e'), backgroundColor: const Color(0xFFEF4444)));
              }
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }
}