import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'edit_event_screen.dart';
import 'proyectos_evento_screen.dart';
import '../services/session_manager.dart';
import '../widgets/modal_crear_evento.dart';
import '../widgets/app_sidebar.dart';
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

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  final _eventoService = EventoService();
  final _rankingService = RankingService();
  final _proyectoService = ProyectoService();
  final TextEditingController _searchController = TextEditingController();
  late Future<List<EventoDTO>> _futureEventos;

  // Estado de la pestaña activa (0: Mis Eventos, 1: Disponibles)
  int _activeTab = 0;
  // Filtro estado (0=Todas, 1=Votación activa, 2=Finalizadas, 3=Sin votación)
  int _filtroEstado = 0;

  // Ranking state
  final Map<int, List<VotacionDTO>?> _votacionesPorEvento = {};
  final Map<int, int?> _selectedVotacionId = {};
  final Map<int, String> _selectedTipoRanking = {};
  final Map<String, Future<List<RankingDTO>>?> _rankingFutures = {};

  // Projects state
  final Map<int, List<dynamic>?> _proyectosPorEvento = {};
  final Set<int> _proyectosLoadingStarted = {};
  final Set<int> _rankingLoadingStarted = {};

  // Invitaciones
  final Set<int> _acknowledgedInvitaciones = {};

  // --- Animadores de Efecto WOW ---
  late AnimationController _bgController;
  late AnimationController _entranceController;

  @override
  void initState() {
    super.initState();
    _futureEventos = _eventoService.obtenerTodos();

    // Controlador para animaciones continuas (Fondo, Logo, Avatar, Notificaciones)
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    )..repeat();

    // Controlador para la animación de entrada en cascada
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _bgController.dispose();
    _entranceController.dispose();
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
      backgroundColor: const Color(0xFFF8FAFC),
      body: Stack(
        children: [
          // Fondo Dinámico en Movimiento (Liquid Gradients)
          _buildAnimatedBackground(),

          SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSidebar(
                  activePage: 'home',
                  isDark: false,
                  onDashboard: () {},
                  onRankings: () => Navigator.push(context, PageRouteBuilder(
                    pageBuilder: (_, __, ___) => const RankingScreen(),
                    transitionsBuilder: (_, anim, __, child) => FadeTransition(
                      opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
                      child: child,
                    ),
                    transitionDuration: const Duration(milliseconds: 350),
                  )),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 24.0, top: 24.0, bottom: 24.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Columna Central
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
                                    if (snapshot.connectionState == ConnectionState.waiting) return _buildLoadingState();
                                    if (snapshot.hasError) return _buildErrorState(snapshot.error);
                                    if (!snapshot.hasData) return _buildLoadingState();
                                    
                                    _entranceController.forward(from: 0.0);
                                    return _buildDashboardContent(snapshot.data!);
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        // Columna Lateral Derecha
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

  // ─── WOW Effect: Fondo Flotante Matemático ───────────────────────────────
  Widget _buildAnimatedBackground() {
    return AnimatedBuilder(
      animation: _bgController,
      builder: (context, child) {
        final time = _bgController.value * 2 * math.pi;
        final floatY1 = math.sin(time) * 40;
        final floatX1 = math.cos(time) * 30;
        final floatY2 = math.cos(time + math.pi) * 50;
        final floatX2 = math.sin(time + math.pi) * 40;

        return Stack(
          children: [
            Positioned(
              top: -150 + floatY1, left: -100 + floatX1,
              child: Transform.scale(
                scale: 1.0 + (math.sin(time) * 0.1),
                child: Container(
                  width: 650, height: 650,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [const Color(0xFF2DD4BF).withOpacity(0.3), const Color(0xFF2DD4BF).withOpacity(0.0)]),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -100 + floatY2, right: -50 + floatX2,
              child: Transform.scale(
                scale: 1.0 + (math.cos(time) * 0.15),
                child: Container(
                  width: 550, height: 550,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [const Color(0xFFEC4899).withOpacity(0.25), const Color(0xFFEC4899).withOpacity(0.0)]),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 250 + (math.sin(time + math.pi / 2) * 20), right: 300 + (math.cos(time + math.pi / 2) * 20),
              child: Transform.scale(
                scale: 1.0 + (math.sin(time * 1.5) * 0.05),
                child: Container(
                  width: 320, height: 320,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [const Color(0xFF8B5CF6).withOpacity(0.15), const Color(0xFF8B5CF6).withOpacity(0.0)]),
                  ),
                ),
              ),
            ),
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
              child: Container(color: Colors.white.withOpacity(0.2)),
            ),
          ],
        );
      },
    );
  }

  // ─── WOW Effect: Logo Animado Rotatorio ────────────────────────────────────
  Widget _buildAnimatedLogo() {
    return AnimatedBuilder(
      animation: _bgController,
      builder: (context, child) {
        final angle = _bgController.value * 2 * math.pi;
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: const [Color(0xFF2DD4BF), Color(0xFFEC4899)],
              begin: Alignment(math.cos(angle), math.sin(angle)),
              end: Alignment(math.cos(angle + math.pi), math.sin(angle + math.pi)),
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: const Color(0xFFEC4899).withOpacity(0.4), blurRadius: 15, offset: const Offset(0, 4))
            ],
          ),
          child: const Icon(Icons.how_to_vote_rounded, color: Colors.white, size: 24),
        );
      },
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 96,
      margin: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.6),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [BoxShadow(color: const Color(0xFF2DD4BF).withOpacity(0.05), blurRadius: 30, offset: const Offset(0, 10))],
      ),
      child: Column(
        children: [
          const SizedBox(height: 28),
          _buildAnimatedLogo(),
          const SizedBox(height: 40),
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
          _buildSidebarItem(Icons.logout_rounded, false, tooltip: 'Cerrar Sesión', iconColor: const Color(0xFFEF4444)),
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  Widget _buildSidebarItem(IconData icon, bool isActive, {required String tooltip, Color? iconColor, VoidCallback? onTap}) {
    return Tooltip(
      message: tooltip, preferBelow: false,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.all(12),
          decoration: isActive
              ? BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 15, offset: const Offset(0, 4))],
                )
              : BoxDecoration(color: Colors.transparent, borderRadius: BorderRadius.circular(16)),
          child: Icon(icon, color: isActive ? const Color(0xFF111827) : (iconColor ?? const Color(0xFF9CA3AF)), size: 24),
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
            Text('Dashboard', style: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w800, color: const Color(0xFF111827))),
            const SizedBox(height: 4),
            Text('¡Qué bueno verte, ${SessionManager.nombre ?? 'Usuario'}!', style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF6B7280))),
          ],
        ),
        Row(
          children: [
            SizedBox(
              width: 280,
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: const Color(0xFF111827)),
                decoration: InputDecoration(
                  hintText: 'Buscar eventos...',
                  hintStyle: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF9CA3AF)),
                  prefixIcon: const Icon(Icons.search_rounded, size: 18, color: Color(0xFF9CA3AF)),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 13),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.85),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(color: Colors.white, width: 2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide(color: const Color(0xFF6366F1).withOpacity(0.3), width: 2),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            ElevatedButton.icon(
              onPressed: _mostrarDialogoCrearEvento,
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Nuevo Evento'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF111827), foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                elevation: 10, shadowColor: const Color(0xFF111827).withOpacity(0.4),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Replica exacta de la lógica puedeVotar de _buildCompactEventCard
  bool _puedeVotarEnEvento(EventoDTO e) {
    final rol = (e.rolUsuario ?? 'NO_INSCRITO').toUpperCase();
    final esTerminado = e.estado == 'FINALIZADO' || e.estado == 'TERMINADO';
    final esInscrito = rol != 'ORGANIZADOR' && rol != 'NO_INSCRITO';
    if (!esInscrito || esTerminado) return false;
    if (e.fechaInicioVotacion != null && e.fechaFinVotacion != null) {
      final ahora = DateTime.now();
      final enVentana = ahora.isAfter(e.fechaInicioVotacion!) && ahora.isBefore(e.fechaFinVotacion!);
      return rol != 'PUBLICO' || enVentana;
    }
    return rol != 'PUBLICO';
  }

  List<EventoDTO> _aplicarFiltroEstado(List<EventoDTO> eventos) {
    if (_filtroEstado == 0) return eventos;
    return eventos.where((e) {
      final rol = (e.rolUsuario ?? 'NO_INSCRITO').toUpperCase();
      final esTerminado = e.estado == 'FINALIZADO' || e.estado == 'TERMINADO';
      final puedeVotar = _puedeVotarEnEvento(e);
      if (_filtroEstado == 1) return puedeVotar;
      if (_filtroEstado == 2) return esTerminado;
      if (_filtroEstado == 3) return !puedeVotar && !esTerminado && rol != 'ORGANIZADOR';
      if (_filtroEstado == 4) return rol == 'ORGANIZADOR';
      return true;
    }).toList();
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

    final filtrados = _activeTab == 0 ? _aplicarFiltroEstado(misEventos) : disponibles;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildGlassStatsCard(misEventos, disponibles),
          const SizedBox(height: 32),
          Row(
            children: [
              _buildTabButton('Mis Eventos', _activeTab == 0, () => setState(() { _activeTab = 0; _filtroEstado = 0; }), misEventos.length),
              const SizedBox(width: 12),
              _buildTabButton('Explorar Disponibles', _activeTab == 1, () => setState(() { _activeTab = 1; _filtroEstado = 0; }), disponibles.length),
            ],
          ),
          if (_activeTab == 0) ...[
            const SizedBox(height: 16),
            _buildFiltroEstadoPills(),
          ],
          const SizedBox(height: 20),

          if (filtrados.isEmpty)
            _buildEmptySection(searchText.isNotEmpty ? 'Sin resultados para la búsqueda' : 'No hay eventos en esta sección', Icons.search_off_rounded)
          else if (_activeTab == 1)
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtrados.length,
              itemBuilder: (context, index) => _buildAnimatedListItem(filtrados[index], index),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 20,
                mainAxisSpacing: 20,
                mainAxisExtent: 268,
              ),
              itemCount: filtrados.length,
              itemBuilder: (context, index) => _buildAnimatedGridItem(filtrados[index], index),
            ),
        ],
      ),
    );
  }

  Widget _buildFiltroEstadoPills() {
    const filtros = [
      (0, 'Todas', Icons.grid_view_rounded),
      (1, 'Votación activa', Icons.how_to_vote_rounded),
      (2, 'Finalizadas', Icons.flag_rounded),
      (3, 'Sin votación', Icons.block_rounded),
      (4, 'Organizo', Icons.manage_accounts_rounded),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filtros.map((f) {
          final isActive = _filtroEstado == f.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() => _filtroEstado = f.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isActive ? const Color(0xFF111827) : Colors.white.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(color: isActive ? const Color(0xFF111827) : const Color(0xFFE5E7EB), width: 1.5),
                  boxShadow: isActive ? [BoxShadow(color: const Color(0xFF111827).withOpacity(0.15), blurRadius: 10, offset: const Offset(0, 3))] : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(f.$3, size: 13, color: isActive ? Colors.white : const Color(0xFF6B7280)),
                    const SizedBox(width: 6),
                    Text(f.$2, style: GoogleFonts.inter(fontSize: 12, fontWeight: isActive ? FontWeight.w700 : FontWeight.w500, color: isActive ? Colors.white : const Color(0xFF6B7280))),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildAnimatedGridItem(EventoDTO evento, int index) {
    final delay = (index * 0.1).clamp(0.0, 1.0);
    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(
        CurvedAnimation(parent: _entranceController, curve: Interval(delay, 1.0, curve: Curves.easeOutCubic)),
      ),
      child: FadeTransition(
        opacity: CurvedAnimation(parent: _entranceController, curve: Interval(delay, 1.0, curve: Curves.easeOut)),
        child: AnimatedHoverCard(child: _buildCompactEventCard(evento)),
      ),
    );
  }

  Widget _buildAnimatedListItem(EventoDTO evento, int index) {
    final delay = (index * 0.08).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(parent: _entranceController, curve: Interval(delay, 1.0, curve: Curves.easeOutBack)),
        ),
        child: FadeTransition(
          opacity: CurvedAnimation(parent: _entranceController, curve: Interval(delay, 1.0, curve: Curves.easeOut)),
          child: AnimatedHoverCard(child: _buildDisponibleListItem(evento)),
        ),
      ),
    );
  }

  Widget _buildGlassStatsCard(List<EventoDTO> misEventos, List<EventoDTO> disponibles) {
    final activos = misEventos.where((e) => e.estado == 'ACTIVO').length;
    final organizados = misEventos.where((e) => (e.rolUsuario ?? '').toUpperCase() == 'ORGANIZADOR').length;

    return AnimatedContainer(
      duration: const Duration(seconds: 1),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.65), borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [BoxShadow(color: const Color(0xFF6366F1).withOpacity(0.08), blurRadius: 40, offset: const Offset(0, 15))],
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
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, color: color, size: 22)),
        const SizedBox(width: 14),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(count, style: GoogleFonts.inter(fontSize: 28, fontWeight: FontWeight.w800, color: const Color(0xFF111827))),
          Text(title, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFF6B7280))),
        ])
      ],
    );
  }

  Widget _buildVerticalDivider() { return Container(height: 40, width: 1.5, color: const Color(0xFFE5E7EB)); }

  Widget _buildTabButton(String label, bool isActive, VoidCallback onTap, int count) {
    return InkWell(
      onTap: onTap, borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isActive ? Colors.white : Colors.transparent, width: 1.5),
          boxShadow: isActive ? [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 4))] : null,
        ),
        child: Row(
          children: [
            Text(label, style: GoogleFonts.inter(fontSize: 14, fontWeight: isActive ? FontWeight.w800 : FontWeight.w500, color: isActive ? const Color(0xFF111827) : const Color(0xFF6B7280))),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: isActive ? const Color(0xFF111827).withOpacity(0.08) : const Color(0xFFE5E7EB).withOpacity(0.5), borderRadius: BorderRadius.circular(10)),
              child: Text('$count', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: isActive ? const Color(0xFF111827) : const Color(0xFF6B7280))),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildDisponibleListItem(EventoDTO evento) {
    Color statusColor; String statusLabel;
    switch (evento.estado) {
      case 'ACTIVO': statusColor = const Color(0xFF059669); statusLabel = 'Activo'; break;
      case 'FINALIZADO':
      case 'TERMINADO': statusColor = const Color(0xFFEF4444); statusLabel = 'Finalizado'; break;
      default: statusColor = const Color(0xFF7C3AED); statusLabel = 'Creado';
    }
    final bool puedeUnirse = evento.estado == 'CREADO' || evento.estado == null;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          Container(
            width: 44, height: 44, decoration: BoxDecoration(color: statusColor.withOpacity(0.15), borderRadius: BorderRadius.circular(14)),
            child: Center(child: Text(evento.nombre.isNotEmpty ? evento.nombre[0].toUpperCase() : '?', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800, color: statusColor))),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(evento.nombre, style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w800, color: const Color(0xFF111827)), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(100)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 6, height: 6, decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle)), const SizedBox(width: 6),
                    Text(statusLabel, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: statusColor)),
                  ]),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (puedeUnirse) ...[
            ElevatedButton(
              onPressed: () => _inscribirseComoPublico(context, evento.id),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF059669).withOpacity(0.1), foregroundColor: const Color(0xFF059669), elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: Text('Unirse', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ] else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(12)),
              child: Text('Cerrado', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF94A3B8))),
            ),
        ],
      ),
    );
  }

  // ─── WOW Effect: Avatar Perfil Animado ─────────────────────────────────────
  Widget _buildAnimatedAvatar() {
    return AnimatedBuilder(
      animation: _bgController,
      builder: (context, child) {
        final angle = _bgController.value * 2 * math.pi;
        return Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: SweepGradient(
              colors: const [Color(0xFF2DD4BF), Color(0xFFEC4899), Color(0xFF6366F1), Color(0xFF2DD4BF)],
              transform: GradientRotation(angle),
            ),
            boxShadow: [BoxShadow(color: const Color(0xFFEC4899).withOpacity(0.4), blurRadius: 10, spreadRadius: 1)],
          ),
          child: CircleAvatar(
            radius: 20, backgroundColor: Colors.white,
            child: CircleAvatar(
              radius: 18, backgroundColor: const Color(0xFFECFDF5),
              backgroundImage: SessionManager.avatarUrl != null && SessionManager.avatarUrl!.isNotEmpty
                  ? NetworkImage(SessionManager.avatarUrl!)
                  : const NetworkImage('https://ui-avatars.com/api/?name=User&background=2DD4BF&color=fff'),
            ),
          ),
        );
      },
    );
  }

  // ─── WOW Effect: Badge Notificación Pulso ──────────────────────────────────
  Widget _buildPulsingBadge(String text) {
    return AnimatedBuilder(
      animation: _bgController,
      builder: (context, child) {
        final scale = 1.0 + (math.sin(_bgController.value * 15 * math.pi) * 0.08);
        return Transform.scale(
          scale: scale,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF6366F1), Color(0xFFEC4899)]),
              borderRadius: BorderRadius.circular(100),
              boxShadow: [BoxShadow(color: const Color(0xFFEC4899).withOpacity(0.5), blurRadius: 8, spreadRadius: 1)],
            ),
            child: Text(text, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white)),
          ),
        );
      },
    );
  }

  Widget _buildRightPanel() {
    return FutureBuilder<List<EventoDTO>>(
      future: _futureEventos,
      builder: (context, snapshot) {
        final todos = snapshot.data ?? [];
        final invitaciones = todos.where((e) {
          final rol = (e.rolUsuario ?? '').toUpperCase();
          return (rol == 'JURADO' || rol == 'PARTICIPANTE') && !_acknowledgedInvitaciones.contains(e.id);
        }).toList();

        return Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.65), borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 5))],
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
                      _buildAnimatedAvatar(),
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
              const Padding(padding: EdgeInsets.symmetric(vertical: 20), child: Divider(color: Color(0xFFE5E7EB), height: 1)),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text('Notificaciones', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800, color: const Color(0xFF111827))),
                      if (invitaciones.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        _buildPulsingBadge('${invitaciones.length}'),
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
                      if (invitaciones.isNotEmpty) ...[
                        Text('Invitaciones', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF6366F1))),
                        const SizedBox(height: 10),
                        ...invitaciones.map((e) => _buildInvitacionCard(e)),
                        const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Divider(color: Color(0xFFE5E7EB), height: 1)),
                      ],

                      if (todos.any((e) => e.estado == 'ACTIVO' && (e.rolUsuario ?? '').toUpperCase() != 'ORGANIZADOR' && (e.rolUsuario ?? '').toUpperCase() != 'NO_INSCRITO'))
                        _buildNotificationItem(icon: Icons.timer_rounded, color: const Color(0xFFF59E0B), title: 'Votaciones activas', subtitle: 'Tienes eventos con votaciones abiertas. ¡Emite tu voto!', time: 'Hoy'),
                      if (invitaciones.isEmpty && todos.where((e) => (e.rolUsuario ?? '').toUpperCase() == 'JURADO').isEmpty)
                        _buildNotificationItem(icon: Icons.explore_rounded, color: const Color(0xFFEC4899), title: 'Descubre eventos', subtitle: 'Explora la pestaña Disponibles para unirte a nuevos eventos.', time: ''),
                      _buildNotificationItem(icon: Icons.rocket_launch_rounded, color: const Color(0xFF2DD4BF), title: 'Registra tu proyecto', subtitle: 'En eventos activos puedes inscribir tu proyecto.', time: ''),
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

    return Container(
      margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.7), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE5E7EB))),
      child: Row(
        children: [
          Container(padding: const EdgeInsets.all(7), decoration: BoxDecoration(color: rolColor.withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: Icon(isJurado ? Icons.gavel_rounded : Icons.person_rounded, color: rolColor, size: 15)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(evento.nombre, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF111827)), maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(rolLabel, style: GoogleFonts.inter(fontSize: 11, color: rolColor, fontWeight: FontWeight.w600)),
          ])),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () { setState(() { _acknowledgedInvitaciones.add(evento.id); _futureEventos = _eventoService.obtenerTodos(); }); },
            child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: const Color(0xFF111827), borderRadius: BorderRadius.circular(8)), child: Text('Aceptar', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white))),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: () => setState(() => _acknowledgedInvitaciones.add(evento.id)),
            child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(8)), child: Text('Ignorar', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF6B7280)))),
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
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color, size: 18)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(title, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF111827))),
              Text(time, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500, color: const Color(0xFF9CA3AF))),
            ]),
            const SizedBox(height: 4),
            Text(subtitle, style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF6B7280), height: 1.4)),
          ])),
        ],
      ),
    );
  }

  // ─── Empty & Loading States ────────────────────────────────────────────────

  Widget _buildEmptySection(String message, IconData icon) {
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.4), borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFE5E7EB))),
      child: Column(children: [
        Icon(icon, size: 36, color: const Color(0xFFD1D5DB)), const SizedBox(height: 12),
        Text(message, style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF9CA3AF)), textAlign: TextAlign.center),
      ]),
    );
  }

  Widget _buildLoadingState() {
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const CircularProgressIndicator(color: Color(0xFF2DD4BF), strokeWidth: 2), const SizedBox(height: 16), Text('Cargando eventos...', style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF6B7280)))]));
  }

  Widget _buildErrorState(Object? error) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFE5E7EB))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.wifi_off_rounded, color: Color(0xFFEF4444), size: 32)),
            const SizedBox(height: 16),
            Text('No se pudo cargar los eventos', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600, color: const Color(0xFF111827))),
            const SizedBox(height: 6),
            Text('$error', style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF6B7280)), textAlign: TextAlign.center),
            const SizedBox(height: 20),
            ElevatedButton.icon(onPressed: () => setState(() { _futureEventos = _eventoService.obtenerTodos(); }), icon: const Icon(Icons.refresh_rounded, size: 16), label: const Text('Reintentar')),
          ],
        ),
      ),
    );
  }

  // ─── Compact event card (Diseño Principal) ────────────────────────────────

  Widget _buildCompactEventCard(EventoDTO evento) {
    final String rol = (evento.rolUsuario ?? 'NO_INSCRITO').toUpperCase();

    Color statusColor; Color statusBg; String statusLabel;
    switch (evento.estado) {
      case 'ACTIVO': statusColor = const Color(0xFF059669); statusBg = const Color(0xFFECFDF5); statusLabel = 'Activo'; break;
      case 'FINALIZADO':
      case 'TERMINADO': statusColor = const Color(0xFFEF4444); statusBg = const Color(0xFFFEF2F2); statusLabel = 'Finalizado'; break;
      default: statusColor = const Color(0xFF7C3AED); statusBg = const Color(0xFFF5F3FF); statusLabel = 'Creado';
    }

    Color rolColor; Color rolBg;
    switch (rol) {
      case 'ORGANIZADOR': rolColor = const Color(0xFF6366F1); rolBg = const Color(0xFFEEF2FF); break;
      case 'JURADO': rolColor = const Color(0xFFD97706); rolBg = const Color(0xFFFFFBEB); break;
      case 'PARTICIPANTE': rolColor = const Color(0xFF2DD4BF); rolBg = const Color(0xFFF0FDFA); break;
      case 'PUBLICO': rolColor = const Color(0xFF0EA5E9); rolBg = const Color(0xFFEFF6FF); break;
      default: rolColor = const Color(0xFF6B7280); rolBg = const Color(0xFFF3F4F6);
    }

    final acciones = _buildAccionesPorRol(evento, context);
    final bool mostrarProyectos = rol != 'NO_INSCRITO';
    final bool esTerminado = evento.estado == 'FINALIZADO' || evento.estado == 'TERMINADO';

    bool puedeVotar = false;
    final bool esInscrito = rol != 'ORGANIZADOR' && rol != 'NO_INSCRITO';
    if (esInscrito) {
      if (evento.fechaInicioVotacion != null && evento.fechaFinVotacion != null) {
        final ahora = DateTime.now();
        final activa = ahora.isAfter(evento.fechaInicioVotacion!) && ahora.isBefore(evento.fechaFinVotacion!);
        puedeVotar = (rol != 'PUBLICO') || activa;
      } else {
        puedeVotar = rol != 'PUBLICO' && !esTerminado;
      }
    }

    if (mostrarProyectos && !esTerminado && !_proyectosLoadingStarted.contains(evento.id)) {
      _proyectosLoadingStarted.add(evento.id);
      Future.microtask(() { if (mounted) _cargarProyectos(evento.id); });
    }
    if (mostrarProyectos && esTerminado && !_rankingLoadingStarted.contains(evento.id)) {
      _rankingLoadingStarted.add(evento.id);
      Future.microtask(() { if (mounted) _cargarVotacionesRanking(evento.id); });
    }

    return Container(
      padding: const EdgeInsets.all(14),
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
                  gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [statusColor.withOpacity(0.2), statusColor.withOpacity(0.05)]),
                  borderRadius: BorderRadius.circular(12), border: Border.all(color: statusColor.withOpacity(0.2)),
                ),
                child: Center(child: Text(evento.nombre.isNotEmpty ? evento.nombre[0].toUpperCase() : '?', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800, color: statusColor))),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(evento.nombre, style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800, color: const Color(0xFF111827)), maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(100)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Container(width: 5, height: 5, decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle)), const SizedBox(width: 3),
                            Text(statusLabel, style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w600, color: statusColor)),
                          ]),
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
              if (rol == 'ORGANIZADOR')
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EditEventScreen(idEvento: evento.id))).then((_) => setState(() => _futureEventos = _eventoService.obtenerTodos())),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF6366F1), Color(0xFF818CF8)]), borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: const Color(0xFF6366F1).withOpacity(0.3), blurRadius: 6, offset: const Offset(0, 2))]),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.edit_rounded, color: Colors.white, size: 11), const SizedBox(width: 4), Text('Admin', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white))]),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PanelProgresoScreen(idEvento: evento.id, nombreEvento: evento.nombre))),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: const Color(0xFF8B5CF6).withOpacity(0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFF8B5CF6).withOpacity(0.3))),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.bar_chart_rounded, color: Color(0xFF8B5CF6), size: 11), const SizedBox(width: 4), Text('Progreso', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF8B5CF6)))]),
                      ),
                    ),
                  ],
                ),
            ],
          ),

          if (acciones.isNotEmpty) ...[
            const Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Divider(color: Color(0xFFE5E7EB), height: 1)),
            Wrap(spacing: 6, runSpacing: 6, children: acciones),
          ],

          if (mostrarProyectos)
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.max,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Divider(color: Color(0xFFE5E7EB), height: 1)),
                  if (esTerminado)
                    Expanded(child: _buildRankingPanel(evento))
                  else
                    Expanded(child: _buildProyectosPanel(evento)),
                ],
              ),
            )
          else
            const Spacer(),

          if (mostrarProyectos) ...[
            const SizedBox(height: 8),
            _buildCardActionBottomButton(evento, puedeVotar, esTerminado, rol),
          ]
        ],
      ),
    );
  }

  Widget _buildCardActionBottomButton(EventoDTO evento, bool puedeVotar, bool esTerminado, String rol) {
    if (esTerminado) {
      return AnimatedShinyButton(
        label: 'Ver Ranking Final', 
        icon: Icons.emoji_events_rounded, 
        colorMain: const Color(0xFFD97706), 
        colorAccent: const Color(0xFFF59E0B),
        onTap: () => Navigator.push(context, PageRouteBuilder(
          pageBuilder: (_, __, ___) => RankingScreen(idEvento: evento.id, nombreEvento: evento.nombre),
          transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut), child: child),
          transitionDuration: const Duration(milliseconds: 350),
        )),
      );
    } else if (puedeVotar) {
      return AnimatedShinyButton(
        label: 'Votar Ahora', 
        icon: Icons.send_rounded, 
        colorMain: const Color(0xFF059669), 
        colorAccent: const Color(0xFF10B981),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProyectosEventoScreen(idEvento: evento.id, nombreEvento: evento.nombre, estadoEvento: evento.estado ?? 'CREADO', rolUsuario: rol))),
      );
    } else if (rol == 'ORGANIZADOR') {
      return AnimatedShinyButton(
        label: 'Ver Proyectos', 
        icon: Icons.folder_open_rounded, 
        colorMain: const Color(0xFF6366F1), 
        colorAccent: const Color(0xFF818CF8),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProyectosEventoScreen(idEvento: evento.id, nombreEvento: evento.nombre, estadoEvento: evento.estado ?? 'CREADO', rolUsuario: rol))),
      );
    } else {
      return const AnimatedShinyButton(
        label: 'Votación no disponible', 
        icon: Icons.block_rounded, 
        colorMain: Color(0xFFDC2626),
        colorAccent: Color(0xFFEF4444),
        onTap: null, 
      );
    }
  }

  // ─── Ranking panel (Optimizado, sin "Ver completo") ────────────────────────
  Widget _buildRankingPanel(EventoDTO evento) {
    final votaciones = _votacionesPorEvento[evento.id];
    if (votaciones == null) return const Center(child: Padding(padding: EdgeInsets.symmetric(vertical: 12), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFD97706)))));
    if (votaciones.isEmpty) return Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text('Sin votaciones para este evento', style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF9CA3AF))));

    final int? selectedId = _selectedVotacionId[evento.id];
    final VotacionDTO selectedVotacion = votaciones.firstWhere((v) => v.id == selectedId, orElse: () => votaciones.first);
    final String tipo = _selectedTipoRanking[evento.id] ?? 'POPULAR';
    final String rankingKey = '${evento.id}_${selectedVotacion.id}_$tipo';
    final Future<List<RankingDTO>>? future = _rankingFutures[rankingKey];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Rankings Finalizados', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w800, color: const Color(0xFF374151))),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: votaciones.map((v) {
              final isSelected = v.id == (selectedId ?? votaciones.first.id);
              return GestureDetector(
                onTap: () {
                  final nuevoTipo = v.votacionPopular ? 'POPULAR' : 'EXPERTA';
                  setState(() { _selectedVotacionId[evento.id] = v.id; _selectedTipoRanking[evento.id] = nuevoTipo; _ensureRankingFuture(evento.id, v.id, nuevoTipo); });
                },
                child: Container(
                  margin: const EdgeInsets.only(right: 6), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: isSelected ? const Color(0xFFD97706) : const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(100)),
                  child: Text(v.nombre, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: isSelected ? Colors.white : const Color(0xFF6B7280))),
                ),
              );
            }).toList(),
          ),
        ),
        if (future != null)
          Expanded(
            child: FutureBuilder<List<RankingDTO>>(
              future: future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: Padding(padding: EdgeInsets.all(8), child: SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 1.5, color: Color(0xFFD97706)))));
                if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) return Padding(padding: const EdgeInsets.only(top: 6), child: Text('Sin datos disponibles', style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF9CA3AF))));

                final entries = snapshot.data!.take(3).toList();
                return SingleChildScrollView(
                  child: Column(
                    children: List.generate(entries.length, (i) {
                      final entry = entries[i];
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(
                          children: [
                            Text('${i + 1}. ', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w800)),
                            Expanded(child: Text(entry.tituloProyecto, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis)),
                            Text(entry.puntuacionTotal.toStringAsFixed(1), style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w800, color: const Color(0xFFD97706))),
                          ],
                        ),
                      );
                    }),
                  ),
                );
              },
            ),
          )
      ],
    );
  }

  // ─── Projects panel (Optimizado, menos alto) ───────────────────────────────
  Widget _buildProyectosPanel(EventoDTO evento) {
    final proyectos = _proyectosPorEvento[evento.id];

    if (proyectos == null) {
      return const Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2DD4BF))));
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Proyectos Registrados (${proyectos.length})', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w800, color: const Color(0xFF374151))),
        const SizedBox(height: 8),
        if (proyectos.isEmpty)
          Text('Nadie ha registrado un proyecto aún...', style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF9CA3AF)))
        else
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: proyectos.map((p) => _buildProyectoMiniCard(p, evento)).toList()),
            ),
          ),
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
        width: 110, margin: const EdgeInsets.only(right: 8), // Más estrecho
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE5E7EB))),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              imagenUrl != null && imagenUrl.isNotEmpty
                  ? Image.network(imagenUrl, height: 48, width: 110, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _projectImagePlaceholder())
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
      height: 48, width: 110, color: const Color(0xFFF0FDFA), // Altura de 48px para dar "aire"
      child: const Center(child: Icon(Icons.rocket_launch_rounded, color: Color(0xFF2DD4BF), size: 18)),
    );
  }

  // ─── Action button helpers ─────────────────────────────────────────────────
  Widget _actionBtn({required IconData icon, required Color color, required String tooltip, VoidCallback? onPressed}) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed, borderRadius: BorderRadius.circular(10),
        child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 16)),
      ),
    );
  }

  Widget _lockedIndicator(String tooltip) {
    return Tooltip(
      message: tooltip,
      child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.lock_outline_rounded, color: Color(0xFF9CA3AF), size: 16)),
    );
  }

  List<Widget> _buildAccionesPorRol(EventoDTO evento, BuildContext context) {
    final String rol = (evento.rolUsuario ?? 'NO_INSCRITO').toUpperCase();
    List<Widget> acciones = [];

    if (rol == 'NO_INSCRITO') {
      if (evento.estado == 'CREADO' || evento.estado == null) {
        acciones.add(_actionBtn(icon: Icons.person_add_rounded, color: const Color(0xFF059669), tooltip: 'Unirse al Evento', onPressed: () => _inscribirseComoPublico(context, evento.id)));
        acciones.add(_actionBtn(icon: Icons.add_box_rounded, color: const Color(0xFFEC4899), tooltip: 'Registrar Proyecto', onPressed: () {
            Navigator.push(context, MaterialPageRoute(builder: (context) => RegistrarProyectoScreen(idEvento: evento.id, nombreEvento: evento.nombre))).then((_) => setState(() => _futureEventos = _eventoService.obtenerTodos()));
        }));
      } else {
        acciones.add(_lockedIndicator('Inscripciones cerradas'));
      }
    }
    
    if (rol == 'PARTICIPANTE' && evento.estado == 'CREADO') {
      acciones.add(_actionBtn(icon: Icons.add_box_rounded, color: const Color(0xFFEC4899), tooltip: 'Registrar Otro Proyecto', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RegistrarProyectoScreen(idEvento: evento.id, nombreEvento: evento.nombre)))));
    }

    return acciones;
  }

  // ─── Dialog / actions ──────────────────────────────────────────────────────
  void _mostrarDialogoCrearEvento() {
    showDialog(
      context: context, barrierColor: Colors.black.withOpacity(0.3),
      builder: (context) => Dialog(backgroundColor: Colors.transparent, insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24), child: const ModalCrearEvento()),
    ).then((_) { setState(() => _futureEventos = _eventoService.obtenerTodos()); });
  }

  void _inscribirseComoPublico(BuildContext context, int idEvento) async {
    try {
      await _eventoService.unirseEvento(idEvento);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('¡Te has unido al evento con éxito!'), backgroundColor: Color(0xFF059669)));
        setState(() => _futureEventos = _eventoService.obtenerTodos());
      }
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al inscribirse: $e'), backgroundColor: const Color(0xFFEF4444)));
    }
  }
}

// ─── CLASE PRIVADA: Tarjeta Interactiva WOW ─────────────────────────────────
class AnimatedHoverCard extends StatefulWidget {
  final Widget child;
  const AnimatedHoverCard({Key? key, required this.child}) : super(key: key);

  @override
  _AnimatedHoverCardState createState() => _AnimatedHoverCardState();
}

class _AnimatedHoverCardState extends State<AnimatedHoverCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        transform: Matrix4.identity(),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.85),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _isHovered ? Colors.white : Colors.white.withOpacity(0.5), width: 1.5),
          boxShadow: [
            if (_isHovered)
              BoxShadow(color: const Color(0xFF2DD4BF).withOpacity(0.12), blurRadius: 30, offset: const Offset(0, 15))
            else
              BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 5)),
          ],
        ),
        child: ClipRRect(borderRadius: BorderRadius.circular(24), child: widget.child),
      ),
    );
  }
}

// ─── CLASE PRIVADA: Botón Degradado Minimalista sin Salto ───────────────────
/// Un botón con un degradado sutil y premium. Al hacer hover no cambia su 
/// tamaño, simplemente invierte sus tonos suavemente para un efecto de luz natural.
class AnimatedShinyButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color colorMain;
  final Color colorAccent;
  final VoidCallback? onTap;

  const AnimatedShinyButton({
    Key? key,
    required this.label,
    required this.icon,
    required this.colorMain,
    required this.colorAccent,
    this.onTap,
  }) : super(key: key);

  @override
  State<AnimatedShinyButton> createState() => _AnimatedShinyButtonState();
}

class _AnimatedShinyButtonState extends State<AnimatedShinyButton> {
  bool _isHovered = false;
  bool get isEnabled => widget.onTap != null;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) {
        if (isEnabled) setState(() => _isHovered = true);
      },
      onExit: (_) {
        if (isEnabled) setState(() => _isHovered = false);
      },
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: _isHovered
                ? [BoxShadow(color: widget.colorMain.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3))]
                : [BoxShadow(color: widget.colorMain.withOpacity(0.1), blurRadius: 2, offset: const Offset(0, 1))],
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              // Inversión súper sutil sin mover el botón
              colors: _isHovered && isEnabled
                  ? [widget.colorAccent, widget.colorMain]
                  : [widget.colorMain, widget.colorAccent],
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(widget.icon, size: 16, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                widget.label,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: 0.2, 
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}