import 'dart:convert';
import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'edit_event_screen.dart';
import 'proyectos_evento_screen.dart';
import '../services/session_manager.dart';
import '../widgets/modal_crear_evento.dart';
import '../widgets/app_sidebar.dart';
import '../widgets/app_dialog.dart';
import '../services/evento_service.dart';
import '../services/proyecto_service.dart';
import '../models/EventoDTO.dart';
import '../models/VotacionDTO.dart';
import '../models/RankingDTO.dart';
import '../services/RankingService.dart';
import '../widgets/votify_loader.dart';
import 'RankingScreen.dart';
import 'RegistrarProyectoScreen.dart';
import 'profile_screen.dart';
import 'panel_progreso_screen.dart';
import 'FaqScreen.dart';
import 'login_screen.dart';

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

  final Set<int> _joiningEvents = {};

  // Invitaciones — persistidas por usuario en SharedPreferences
  final Set<int> _acceptedInvitaciones = {};
  final Set<int> _rejectedInvitaciones = {};

  // Actividades extra (eventos creados, eliminados, cambios de estado)
  final List<Map<String, dynamic>> _actividadExtra = [];

  // Último estado conocido de cada evento para detectar transiciones
  final Map<int, String> _prevEventStates = {};

  // --- Animadores de Efecto WOW ---
  late AnimationController _bgController;
  late AnimationController _entranceController;
  Future<List<EventoDTO>>? _lastAnimatedFuture;

  static const Map<String, Color> _actividadColorMap = {
    'created':  Color(0xFF6366F1),
    'deleted':  Color(0xFFEF4444),
    'started':  Color(0xFF10B981),
    'finished': Color(0xFF8B5CF6),
    'joined':   Color(0xFF2DD4BF),
    'declined': Color(0xFF9CA3AF),
    'welcome':  Color(0xFF6366F1),
  };

  String get _prefKeyActividad  => 'actividad_extra_${SessionManager.idUsuario ?? 0}';
  String get _prefKeyAccepted   => 'invitaciones_aceptadas_${SessionManager.idUsuario ?? 0}';
  String get _prefKeyRejected => 'invitaciones_rechazadas_${SessionManager.idUsuario ?? 0}';

  Future<void> _loadInvitacionesEstado() async {
    final prefs = await SharedPreferences.getInstance();
    final accepted = prefs.getStringList(_prefKeyAccepted) ?? [];
    final rejected = prefs.getStringList(_prefKeyRejected) ?? [];
    if (mounted) {
      setState(() {
        _acceptedInvitaciones.addAll(accepted.map(int.parse));
        _rejectedInvitaciones.addAll(rejected.map(int.parse));
      });
    }
  }

  Future<void> _persistInvitacionesEstado() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_prefKeyAccepted, _acceptedInvitaciones.map((e) => e.toString()).toList());
    await prefs.setStringList(_prefKeyRejected, _rejectedInvitaciones.map((e) => e.toString()).toList());
  }

  Future<void> _loadActividadExtra() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefKeyActividad);
    if (raw == null || raw.isEmpty) return;
    try {
      final List<dynamic> decoded = jsonDecode(raw);
      if (!mounted) return;
      setState(() {
        _actividadExtra.addAll(decoded.map<Map<String, dynamic>>((item) {
          final type = item['type'] as String;
          return {
            'type': type,
            'color': _actividadColorMap[type] ?? const Color(0xFF6B7280),
            'title': item['title'] as String,
            'subtitle': item['subtitle'] as String,
          };
        }));
      });
    } catch (_) {}
  }

  Future<void> _persistActividadExtra() async {
    final prefs = await SharedPreferences.getInstance();
    final data = _actividadExtra.map((item) => {
      'type': item['type'],
      'title': item['title'],
      'subtitle': item['subtitle'],
    }).toList();
    await prefs.setString(_prefKeyActividad, jsonEncode(data));
  }

  Future<void> _aceptarInvitacion(EventoDTO evento, String rolLabel) async {
    setState(() {
      _acceptedInvitaciones.add(evento.id);
      _actividadExtra.insert(0, {
        'type': 'joined',
        'color': const Color(0xFF2DD4BF),
        'title': 'Te has unido a "${evento.nombre}"',
        'subtitle': 'Eres $rolLabel en este evento.',
      });
      _futureEventos = _eventoService.obtenerTodos()
        ..then((evs) { if (mounted) setState(() => _detectStateChanges(evs)); });
    });
    await _persistInvitacionesEstado();
    await _persistActividadExtra();
  }

  Future<void> _rechazarInvitacion(EventoDTO evento) async {
    try {
      final participantes = await _eventoService.obtenerParticipantes(evento.id);
      final propio = participantes.where((p) => p.idUsuario == SessionManager.idUsuario).firstOrNull;
      if (propio != null) {
        await _eventoService.eliminarParticipante(propio.id);
      }
    } catch (_) {
      if (mounted) mostrarAlerta(context, 'No se pudo rechazar la invitación. Inténtalo de nuevo.', esError: true);
      return;
    }
    if (!mounted) return;
    setState(() {
      _rejectedInvitaciones.add(evento.id);
      _actividadExtra.insert(0, {
        'type': 'declined',
        'color': const Color(0xFF9CA3AF),
        'title': 'Has decidido no participar',
        'subtitle': 'No te unirás a "${evento.nombre}".',
      });
      _futureEventos = _eventoService.obtenerTodos()
        ..then((evs) { if (mounted) setState(() => _detectStateChanges(evs)); });
    });
    await _persistInvitacionesEstado();
    await _persistActividadExtra();
  }

  bool _isInvitacionPendiente(EventoDTO e) {
    final rol = (e.rolUsuario ?? '').toUpperCase();
    if (rol != 'JURADO' && rol != 'PARTICIPANTE') return false;
    return !_acceptedInvitaciones.contains(e.id) && !_rejectedInvitaciones.contains(e.id);
  }

  void _validarAcceso(EventoDTO evento, VoidCallback onNavegar) {
    if (_isInvitacionPendiente(evento)) {
      mostrarAlerta(
        context,
        'Para poder entrar primero tienes que aceptar la invitación en el panel de Actividad.',
        titulo: 'Invitación Pendiente',
      );
      return;
    }
    onNavegar();
  }

  void _detectStateChanges(List<EventoDTO> eventos) {
    bool changed = false;
    bool invitesChanged = false;

    for (final e in eventos) {
      final prev = _prevEventStates[e.id];
      final curr = (e.estado ?? '').toUpperCase();
      final rol = (e.rolUsuario ?? '').toUpperCase();

      // Autocuración de invitaciones
      if (rol == 'JURADO' || rol == 'PARTICIPANTE') {
        if (_rejectedInvitaciones.contains(e.id)) {
          _rejectedInvitaciones.remove(e.id);
          invitesChanged = true;
        }
      } else {
        if (_acceptedInvitaciones.contains(e.id)) {
          _acceptedInvitaciones.remove(e.id);
          invitesChanged = true;
        }
        if (_rejectedInvitaciones.contains(e.id)) {
          _rejectedInvitaciones.remove(e.id);
          invitesChanged = true;
        }
      }

      if (prev != null && prev != curr) {
        if (curr == 'ACTIVO') {
          _actividadExtra.insert(0, {
            'type': 'started',
            'color': const Color(0xFF10B981),
            'title': 'El evento "${e.nombre}" ha comenzado',
            'subtitle': 'La votación está ahora activa.',
          });
          changed = true;
        } else if (curr == 'FINALIZADO' || curr == 'TERMINADO') {
          _actividadExtra.insert(0, {
            'type': 'finished',
            'color': const Color(0xFF8B5CF6),
            'title': 'El evento "${e.nombre}" ha finalizado',
            'subtitle': 'La votación ha sido cerrada.',
          });
          changed = true;
        }
      }
      _prevEventStates[e.id] = curr;
    }
    if (changed) _persistActividadExtra();
    if (invitesChanged) _persistInvitacionesEstado();
  }

  @override
  void initState() {
    super.initState();

    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    )..repeat();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    // Cargar prefs PRIMERO, luego eventos — elimina la race condition
    // donde eventos llegaban antes que SharedPreferences en localhost
    _futureEventos = _cargarPrefsYEventos();
  }

  Future<List<EventoDTO>> _cargarPrefsYEventos() async {
    await _loadInvitacionesEstado();
    await _loadActividadExtra();
    final eventos = await _eventoService.obtenerTodos();
    if (mounted) setState(() => _detectStateChanges(eventos));
    return eventos;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _bgController.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  void _cerrarSesion() async {
    final confirmar = await mostrarConfirmacion(
      context,
      '¿Estás seguro de que quieres cerrar sesión?',
      titulo: 'Cerrar Sesión',
      textoConfirmar: 'Cerrar sesión',
      icono: Icons.logout_rounded,
    );

    if (confirmar != true) return;

    await SessionManager.logout();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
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
          // Si tiene ambos tipos activos, pedimos sin filtro (todos los votos combinados)
          // para que nunca quede vacío por filtrar solo popular o solo experta
          String tipoDefault;
          if (first.votacionPopular && !first.votacionExperta) tipoDefault = 'POPULAR';
          else if (first.votacionExperta && !first.votacionPopular) tipoDefault = 'EXPERTA';
          else tipoDefault = 'TODOS';
          _selectedTipoRanking[idEvento] = tipoDefault;
          _ensureRankingFuture(idEvento, first.id, tipoDefault);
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

  Future<void> _cargarProyectos(int idEvento, {bool forceRefresh = false, String rol = ''}) async {
    if (!forceRefresh && _proyectosPorEvento[idEvento] != null) return;
    try {
      final proyectos = await _proyectoService.obtenerProyectosPorEvento(
        idEvento,
        rol: rol,
        idUsuario: rol.toUpperCase() == 'PARTICIPANTE' ? SessionManager.idUsuario : null,
      );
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
                  onLogout: _cerrarSesion,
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
                                    if (snapshot.hasError) return _buildErrorState("El servicio no está disponible en este momento, inténtelo de nuevo más tarde.");
                                    if (!snapshot.hasData) return _buildLoadingState();
                                    
                                    if (_lastAnimatedFuture != _futureEventos) {
                                      _lastAnimatedFuture = _futureEventos;
                                      _entranceController.forward(from: 0.0);
                                    }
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
          clipBehavior: Clip.hardEdge,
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
                    gradient: RadialGradient(colors: [const Color(0xFFEC4899).withOpacity(0.45), const Color(0xFFEC4899).withOpacity(0.0)]),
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
          _buildSidebarItem(Icons.logout_rounded, false, tooltip: 'Cerrar Sesión', iconColor: const Color(0xFFEF4444), onTap: _cerrarSesion),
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
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FaqScreen())),
                    icon: const Icon(Icons.help_outline_rounded, size: 16),
                    label: const Text('Ayuda'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2DD4BF),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      elevation: 0,
                    ),
                  ),
                const SizedBox(width: 8),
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
      if (rol == 'NO_INSCRITO') return false;
      if (_isInvitacionPendiente(e)) return false;
      return e.nombre.toLowerCase().contains(searchText);
    }).toList();

    final disponibles = todos.where((e) {
      final rol = (e.rolUsuario ?? 'NO_INSCRITO').toUpperCase();
      if (_isInvitacionPendiente(e)) return false;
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
                mainAxisExtent: 300,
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
    final bool puedeUnirse = evento.estado != 'FINALIZADO' && evento.estado != 'TERMINADO';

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
            _joiningEvents.contains(evento.id)
                ? const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: VotifyLoader(dotSize: 6),
                  )
                : ElevatedButton(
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

        final List<Map<String, dynamic>> items = List.from(_actividadExtra);
        for (final e in todos) {
          final rol = (e.rolUsuario ?? '').toUpperCase();
          if (rol != 'JURADO' && rol != 'PARTICIPANTE') continue;
          if (_acceptedInvitaciones.contains(e.id)) continue;
          if (_rejectedInvitaciones.contains(e.id)) continue;
          final rolLabel = rol == 'JURADO' ? 'Jurado' : 'Participante';
          items.add({'type': 'invite', 'color': const Color(0xFF10B981), 'title': e.nombre, 'subtitle': 'Te han invitado como $rolLabel', 'evento': e});
        }
        items.add({'type': 'welcome', 'color': const Color(0xFF6366F1), 'title': '¡Crea tu primer evento!', 'subtitle': 'Pulsa el botón + para empezar.'});
        items.add({'type': 'welcome', 'color': const Color(0xFF6366F1), 'title': '¡Bienvenido a Votify!', 'subtitle': 'Has creado tu cuenta. Échale un vistazo a nuestra sección de ayuda.'});
        final pendingInvites = items.where((i) => i['type'] == 'invite').length;

        return Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.65),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 5))],
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(SessionManager.nombre ?? 'Usuario', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: const Color(0xFF111827))),
                          Text('Ver mi perfil', style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF6B7280))),
                        ]),
                      ),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF9CA3AF)),
                    ],
                  ),
                ),
              ),
              const Padding(padding: EdgeInsets.symmetric(vertical: 18), child: Divider(color: Color(0xFFE5E7EB), height: 1)),
              Row(
                children: [
                  Text('Actividad', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w800, color: const Color(0xFF111827))),
                  if (pendingInvites > 0) ...[const SizedBox(width: 8), _buildPulsingBadge('$pendingInvites')],
                ],
              ),
              const SizedBox(height: 18),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    children: List.generate(items.length, (i) => _buildTimelineItem(items[i], i == items.length - 1)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTimelineItem(Map<String, dynamic> item, bool isLast) {
    final color = item['color'] as Color;
    final isInvite = item['type'] == 'invite';
    final evento = item['evento'] as EventoDTO?;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 18,
            child: Column(
              children: [
                const SizedBox(height: 2),
                Container(
                  width: 9, height: 9,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle, boxShadow: [BoxShadow(color: color.withOpacity(0.45), blurRadius: 5, spreadRadius: 1)]),
                ),
                if (!isLast)
                  Expanded(
                    child: Center(
                      child: Container(width: 1.5, color: const Color(0xFFE5E7EB), margin: const EdgeInsets.symmetric(vertical: 4)),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item['title'], style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF111827))),
                  const SizedBox(height: 2),
                  Text(item['subtitle'], style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF6B7280), height: 1.4)),
                  if (isInvite && evento != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            final rolLabel = (item['subtitle'] as String).replaceFirst('Te han invitado como ', '');
                            _aceptarInvitacion(evento, rolLabel);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(color: const Color(0xFF10B981), borderRadius: BorderRadius.circular(8)),
                            child: Text('Aceptar', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => _rechazarInvitacion(evento),
                          child: Text('Rechazar', style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF9CA3AF))),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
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
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const VotifyLoader(), const SizedBox(height: 20), Text('Cargando eventos...', style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF6B7280)))]));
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
      Future.microtask(() { if (mounted) _cargarProyectos(evento.id, rol: rol); });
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
                  color: statusColor.withAlpha(28),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: statusColor.withAlpha(55), width: 1),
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
                    Wrap(
                      spacing: 5,
                      runSpacing: 3,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(100)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Container(width: 5, height: 5, decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle)), const SizedBox(width: 3),
                            Text(statusLabel, style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w600, color: statusColor)),
                          ]),
                        ),
                        if (rol != 'NO_INSCRITO')
                          Container(
                            constraints: const BoxConstraints(maxWidth: 86),
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(color: rolBg, borderRadius: BorderRadius.circular(100)),
                            child: Text(rol, style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w600, color: rolColor), overflow: TextOverflow.ellipsis),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (rol == 'ORGANIZADOR')
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Tooltip(
                      message: 'Administrar evento',
                      child: GestureDetector(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EditEventScreen(idEvento: evento.id))).then((result) {
                          setState(() {
                            _futureEventos = _eventoService.obtenerTodos()
                              ..then((evs) { if (mounted) setState(() => _detectStateChanges(evs)); });
                            if (result is Map && result['deleted'] == true) {
                              final nombre = result['nombre'] as String? ?? 'evento';
                              _actividadExtra.insert(0, {
                                'type': 'deleted',
                                'color': const Color(0xFFEF4444),
                                'title': 'Has eliminado "$nombre"',
                                'subtitle': 'El evento fue eliminado permanentemente.',
                              });
                            }
                          });
                          _persistActividadExtra();
                        }),
                        child: Container(
                          width: 32, height: 32,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFF6366F1), Color(0xFF818CF8)]),
                            borderRadius: BorderRadius.circular(9),
                            boxShadow: [BoxShadow(color: const Color(0xFF6366F1).withAlpha(70), blurRadius: 6, offset: const Offset(0, 2))],
                          ),
                          child: const Icon(Icons.edit_rounded, color: Colors.white, size: 14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Tooltip(
                      message: 'Ver progreso',
                      child: GestureDetector(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PanelProgresoScreen(idEvento: evento.id, nombreEvento: evento.nombre))),
                        child: Container(
                          width: 32, height: 32,
                          decoration: BoxDecoration(
                            color: const Color(0xFF8B5CF6).withAlpha(26),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: const Color(0xFF8B5CF6).withAlpha(77)),
                          ),
                          child: const Icon(Icons.bar_chart_rounded, color: Color(0xFF8B5CF6), size: 14),
                        ),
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

          if (mostrarProyectos) ...[
            const Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Divider(color: Color(0xFFE5E7EB), height: 1)),
            Expanded(
              child: esTerminado
                  ? _buildRankingPanel(evento)
                  : _buildProyectosPanel(evento),
            ),
            const SizedBox(height: 8),
            _buildCardActionBottomButton(evento, puedeVotar, esTerminado, rol),
          ] else
            const Spacer(),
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
        onTap: () => _validarAcceso(evento, () => Navigator.push(context, PageRouteBuilder(
          pageBuilder: (_, __, ___) => RankingScreen(idEvento: evento.id, nombreEvento: evento.nombre, rolUsuario: rol),
          transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut), child: child),
          transitionDuration: const Duration(milliseconds: 350),
        ))),
      );
    } else if (puedeVotar && evento.estado == 'ACTIVO') {
      return AnimatedShinyButton(
        label: 'Votar Ahora', 
        icon: Icons.send_rounded, 
        colorMain: const Color(0xFF059669), 
        colorAccent: const Color(0xFF10B981),
        onTap: () => _validarAcceso(evento, () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProyectosEventoScreen(idEvento: evento.id, nombreEvento: evento.nombre, estadoEvento: evento.estado ?? 'CREADO', rolUsuario: rol)))),
      );
    } else if (rol == 'ORGANIZADOR' || evento.estado == 'CREADO' || evento.estado == null) {
      return AnimatedShinyButton(
        label: 'Ver Proyectos', 
        icon: Icons.folder_open_rounded, 
        colorMain: const Color(0xFF6366F1), 
        colorAccent: const Color(0xFF818CF8),
        onTap: () => _validarAcceso(evento, () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProyectosEventoScreen(idEvento: evento.id, nombreEvento: evento.nombre, estadoEvento: evento.estado ?? 'CREADO', rolUsuario: rol)))),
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
    if (votaciones == null) return const Center(child: Padding(padding: EdgeInsets.symmetric(vertical: 8), child: VotifyLoader(dotSize: 7)));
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
                  String nuevoTipo;
                  if (v.votacionPopular && !v.votacionExperta) nuevoTipo = 'POPULAR';
                  else if (v.votacionExperta && !v.votacionPopular) nuevoTipo = 'EXPERTA';
                  else nuevoTipo = 'TODOS';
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
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) {
                final slide = Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut));
                return FadeTransition(opacity: animation, child: SlideTransition(position: slide, child: child));
              },
              child: FutureBuilder<List<RankingDTO>>(
                key: ValueKey(rankingKey),
                future: future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: Padding(padding: EdgeInsets.all(6), child: VotifyLoader(dotSize: 6)));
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
            ),
          )
      ],
    );
  }

  // ─── Projects panel ────────────────────────────────────────────────────────
  Widget _buildProyectosPanel(EventoDTO evento) {
    final String rol = (evento.rolUsuario ?? 'NO_INSCRITO').toUpperCase();
    final proyectos = _proyectosPorEvento[evento.id];

    if (proyectos == null) {
      return const Center(child: VotifyLoader(dotSize: 7));
    }

    final aprobados = proyectos.where((p) => p['aprobado'] == true).toList();
    final pendientes = proyectos.where((p) => p['aprobado'] != true).toList();
    final mostrarPendientes = (rol == 'ORGANIZADOR' || rol == 'PARTICIPANTE') && pendientes.isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Proyectos (${aprobados.length})',
              style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w800, color: const Color(0xFF374151)),
            ),
            if (mostrarPendientes) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.hourglass_top_rounded, size: 9, color: Color(0xFFD97706)),
                    const SizedBox(width: 3),
                    Text(
                      '${pendientes.length} pendiente${pendientes.length > 1 ? 's' : ''}',
                      style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: const Color(0xFFD97706)),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        if (aprobados.isEmpty)
          Text('Aún no hay proyectos aprobados.', style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF9CA3AF)))
        else
          Flexible(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: aprobados.map((p) => _buildProyectoMiniCard(p, evento)).toList(),
              ),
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
      onTap: () => _validarAcceso(evento, () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProyectosEventoScreen(idEvento: evento.id, nombreEvento: evento.nombre, estadoEvento: evento.estado ?? 'CREADO', rolUsuario: rol)))),
      child: Container(
        width: 110,
        height: 80,
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE5E7EB))),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              imagenUrl != null && imagenUrl.isNotEmpty
                  ? Image.network(imagenUrl, height: 48, width: 110, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _projectImagePlaceholder())
                  : _projectImagePlaceholder(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 5.0),
                child: Text(titulo, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _projectImagePlaceholder() {
    return Container(
      height: 48, width: 110, color: const Color(0xFFF0FDFA),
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
      if (evento.estado != 'FINALIZADO' && evento.estado != 'TERMINADO') {
        if (_joiningEvents.contains(evento.id)) {
          acciones.add(const Padding(padding: EdgeInsets.all(6), child: VotifyLoader(dotSize: 6)));
        } else {
          acciones.add(_actionBtn(icon: Icons.person_add_rounded, color: const Color(0xFF059669), tooltip: 'Unirse al Evento', onPressed: () => _inscribirseComoPublico(context, evento.id)));
        }
        acciones.add(_actionBtn(icon: Icons.add_box_rounded, color: const Color(0xFFEC4899), tooltip: 'Registrar Proyecto', onPressed: () {
            Navigator.push(context, MaterialPageRoute(builder: (context) => RegistrarProyectoScreen(idEvento: evento.id, nombreEvento: evento.nombre))).then((result) {
              if (result == true) {
                _cargarProyectos(evento.id, forceRefresh: true, rol: (evento.rolUsuario ?? '').toUpperCase());
              }
              setState(() => _futureEventos = _eventoService.obtenerTodos());
            });
        }));
      } else {
        acciones.add(_lockedIndicator('Inscripciones cerradas'));
      }
    }
    
    if (rol == 'PARTICIPANTE' && evento.estado == 'CREADO') {
      acciones.add(_actionBtn(icon: Icons.add_box_rounded, color: const Color(0xFFEC4899), tooltip: 'Registrar Otro Proyecto', onPressed: () => _validarAcceso(evento, () => Navigator.push(context, MaterialPageRoute(builder: (_) => RegistrarProyectoScreen(idEvento: evento.id, nombreEvento: evento.nombre))).then((result) {
        if (result == true) {
          _cargarProyectos(evento.id, forceRefresh: true, rol: rol);
        }
      }))));
    }

    return acciones;
  }

  // ─── Dialog / actions ──────────────────────────────────────────────────────
  void _mostrarDialogoCrearEvento() {
    showDialog(
      context: context, barrierColor: Colors.black.withOpacity(0.3),
      builder: (context) => Dialog(backgroundColor: Colors.transparent, insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24), child: const ModalCrearEvento()),
    ).then((result) {
      setState(() {
        _futureEventos = _eventoService.obtenerTodos()
          ..then((evs) { if (mounted) setState(() => _detectStateChanges(evs)); });
        if (result is String && result.isNotEmpty) {
          _actividadExtra.insert(0, {
            'type': 'created',
            'color': const Color(0xFF6366F1),
            'title': 'Has creado "$result"',
            'subtitle': 'Eres organizador de este evento.',
          });
        }
      });
      _persistActividadExtra();
    });
  }

  void _inscribirseComoPublico(BuildContext context, int idEvento) async {
    if (_joiningEvents.contains(idEvento)) return;
    setState(() => _joiningEvents.add(idEvento));

    try {
      await _eventoService.unirseEvento(idEvento);
      if (context.mounted) {
        mostrarAlerta(context, '¡Te has unido al evento con éxito!', esExito: true);
      }
    } catch (e) {
      if (context.mounted) {
        mostrarAlerta(context, 'No se pudo completar la inscripción.\n\nDetalle: $e', esError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _joiningEvents.remove(idEvento);
          _futureEventos = _eventoService.obtenerTodos()
            ..then((evs) { if (mounted) setState(() => _detectStateChanges(evs)); });
        });
      }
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
