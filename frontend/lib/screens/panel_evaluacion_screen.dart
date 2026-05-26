import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../services/session_manager.dart';
import '../services/voto_service.dart';
import '../services/criterio_service.dart';
import '../models/voto_bulk_dto.dart';
import '../models/votacion_criterio_dto.dart';
import '../widgets/app_dialog.dart';
import 'package:url_launcher/url_launcher.dart';

class PanelEvaluacionScreen extends StatefulWidget {
  final int idProyecto;
  final int idEvento;
  final String tituloProyecto;
  final int idVotacion;
  final String descripcionProyecto;
  final String? imagenUrl;
  final List<dynamic> archivos;

  const PanelEvaluacionScreen({
    super.key,
    required this.idProyecto,
    required this.idEvento,
    required this.idVotacion,
    required this.tituloProyecto,
    required this.descripcionProyecto,
    this.imagenUrl,
    this.archivos = const [],
  });

  @override
  State<PanelEvaluacionScreen> createState() => _PanelEvaluacionScreenState();
}

class _PanelEvaluacionScreenState extends State<PanelEvaluacionScreen> with TickerProviderStateMixin {
  final _votoService = VotoService();
  final _criterioService = CriterioService();
  final _comentarioController = TextEditingController();
  final _repartoController = TextEditingController();

  int _puntuacionSeleccionada = 0;
  double _puntosReparto = 0;
  int? _posicionRanking;
  double _puntosGastadosAnteriormente = 0.0;
  List<dynamic> _sesionesVotacion = [];
  bool _enviando = false;
  bool _cargandoSesiones = true;
  bool _mostrarExito = false;
  bool _comentariosObligatorios = false;

  // Estado para la animación de pulsación del botón
  bool _isBotonPresionado = false;

  List<VotacionCriterioDTO> _criteriosMulticriterio = [];
  Map<int, double> _notasMulticriterio = {};
  List<double> _puntuacionesEmitidasRanking = [];

  // Animaciones
  late AnimationController _bgController;
  late Animation<Offset> _orb1Animation;
  late Animation<Offset> _orb2Animation;
  late AnimationController _successController;

  @override
  void initState() {
    super.initState();
    
    // Configuración del fondo animado
    _bgController = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat(reverse: true);
    _orb1Animation = Tween<Offset>(begin: const Offset(-0.1, -0.2), end: const Offset(0.2, 0.3)).animate(CurvedAnimation(parent: _bgController, curve: Curves.easeInOutSine));
    _orb2Animation = Tween<Offset>(begin: const Offset(0.2, 0.2), end: const Offset(-0.3, -0.1)).animate(CurvedAnimation(parent: _bgController, curve: Curves.easeInOutSine));

    // Animación de éxito WOW
    _successController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));

    _cargarSesiones();
  }

  @override
  void dispose() {
    _comentarioController.dispose();
    _repartoController.dispose();
    _bgController.dispose();
    _successController.dispose();
    super.dispose();
  }

  Future<void> _cargarSesiones() async {
    try {
      final sesiones = await _votoService.obtenerSesionesVotacion(widget.idEvento);
      setState(() {
        _sesionesVotacion = sesiones;
        _cargandoSesiones = false;
        // Leer configuración de comentarios obligatorios de la votación actual
        final s = sesiones.firstWhere((v) => v['id'] == widget.idVotacion, orElse: () => null);
        if (s != null) {
          _comentariosObligatorios = s['comentariosObligatorios'] == true;
        }
      });
      _cargarPuntosGastadosSiEsReparto(widget.idVotacion);
      if (_obtenerMecanicaActual() == 'MULTICRITERIO') {
        await _cargarCriteriosMulticriterio(widget.idVotacion);
      }
      if (_obtenerMecanicaActual() == 'RANKING') {
        await _cargarPuntuacionesEmitidasRanking(widget.idVotacion);
      }
    } catch (e) {
      if (mounted) setState(() => _cargandoSesiones = false);
    }
  }

  Future<void> _cargarPuntosGastadosSiEsReparto(int idVotacion) async {
    final s = _sesionesVotacion.firstWhere((v) => v['id'] == idVotacion, orElse: () => null);
    if (s != null && s['tipoMecanica'] == 'REPARTO') {
      try {
        final int idUsr = SessionManager.idUsuario ?? 0;
        final gastados = await _votoService.obtenerPuntosGastados(idVotacion, idUsr);
        if (mounted) setState(() => _puntosGastadosAnteriormente = gastados);
      } catch (e) {}
    }
  }

  Future<void> _cargarPuntuacionesEmitidasRanking(int idVotacion) async {
    try {
      final int idUsr = SessionManager.idUsuario ?? 0;
      final url = Uri.parse('http://127.0.0.1:8080/api/votaciones/$idVotacion/puntuaciones-emitidas/usuario/$idUsr');
      final response = await http.get(url, headers: {
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Bearer ${SessionManager.token}',
      });
      if (response.statusCode == 200) {
        final List<dynamic> datos = json.decode(response.body);
        if (mounted) {
          setState(() {
            _puntuacionesEmitidasRanking = datos.map((e) => (e as num).toDouble()).toList();
          });
        }
      }
    } catch (e) {}
  }

  Future<void> _cargarCriteriosMulticriterio(int idVotacion) async {
    try {
      final criterios = await _criterioService.obtenerCriteriosDeVotacion(idVotacion);
      if (mounted) setState(() { _criteriosMulticriterio = criterios; });
    } catch (e) {}
  }

  String _obtenerMecanicaActual() {
    if (_sesionesVotacion.isEmpty) return 'ESTANDAR';
    final s = _sesionesVotacion.firstWhere((v) => v['id'] == widget.idVotacion, orElse: () => null);
    return s != null ? (s['tipoMecanica'] ?? 'ESTANDAR') : 'ESTANDAR';
  }

  void _lanzarAnimacionExito() async {
    setState(() {
      _enviando = false;
      _mostrarExito = true;
    });
    _successController.forward();
    await Future.delayed(const Duration(milliseconds: 2200));
    if (mounted) Navigator.pop(context);
  }

  Future<void> _enviarVoto() async {
    final mecanica = _obtenerMecanicaActual();

    // Validar comentario obligatorio (aplica a todas las mecánicas)
    if (_comentariosObligatorios && _comentarioController.text.trim().isEmpty) {
      mostrarAlerta(context, 'El feedback es obligatorio en esta votación. Por favor añade un comentario antes de enviar.');
      return;
    }

    if (mecanica == 'MULTICRITERIO') {
      for (final c in _criteriosMulticriterio) {
        final nota = _notasMulticriterio[c.idCriterio];
        if (nota == null) {
          mostrarAlerta(context, 'Ingresa una nota para el criterio: ${c.nombre}');
          return;
        }
        if (nota < c.valorMin || nota > c.valorMax) {
          mostrarAlerta(context, 'La nota de "${c.nombre}" debe estar entre ${c.valorMin.toStringAsFixed(0)} y ${c.valorMax.toStringAsFixed(0)}');
          return;
        }
      }

      final notas = _criteriosMulticriterio.map((c) => {'idCriterio': c.idCriterio, 'nota': _notasMulticriterio[c.idCriterio]!}).toList();

      setState(() => _enviando = true);
      try {
        await _votoService.enviarVotoMulticriterio(
          idUsuario: SessionManager.idUsuario ?? 0,
          idVotacion: widget.idVotacion,
          idProyecto: widget.idProyecto,
          comentario: _comentarioController.text.isNotEmpty ? _comentarioController.text : null,
          notas: notas,
        );
        _lanzarAnimacionExito();
      } catch (e) {
        if (mounted) {
          mostrarAlerta(context, 'No se pudo registrar el voto. Verifica tu conexión e inténtalo de nuevo.\n\nDetalle: $e', esError: true);
        }
        setState(() => _enviando = false);
      }
      return;
    }

    double puntuacionFinal = 0;

    if (mecanica == 'ESTANDAR') {
      if (_puntuacionSeleccionada == 0) {
        mostrarAlerta(context, 'Selecciona una puntuación del 1 al 10 antes de enviar.');
        return;
      }
      puntuacionFinal = _puntuacionSeleccionada.toDouble();
    } else if (mecanica == 'REPARTO') {
      if (_puntosReparto <= 0) {
        mostrarAlerta(context, 'Asigna una cantidad de puntos mayor a 0 antes de enviar.');
        return;
      }

      double puntosMaximos = 100.0;
      final s = _sesionesVotacion.firstWhere((v) => v['id'] == widget.idVotacion, orElse: () => null);
      if (s != null && s['puntosMaximos'] != null) {
        puntosMaximos = (s['puntosMaximos'] as num).toDouble();
      }
      double restantes = puntosMaximos - _puntosGastadosAnteriormente;
      if (_puntosReparto > restantes) {
        mostrarAlerta(context, 'No tienes suficientes puntos disponibles.\nMáximo disponible: ${restantes.toInt()} pts.');
        return;
      }
      puntuacionFinal = _puntosReparto;
    } else if (mecanica == 'RANKING') {
      if (_posicionRanking == null) {
        mostrarAlerta(context, 'Selecciona una posición del podio (Oro, Plata o Bronce) antes de enviar.');
        return;
      }
      if (_posicionRanking == 1) puntuacionFinal = 10.0;
      if (_posicionRanking == 2) puntuacionFinal = 5.0;
      if (_posicionRanking == 3) puntuacionFinal = 3.0;
    }

    setState(() => _enviando = true);
    try {
      await _votoService.enviarVotacionBulk(VotoBulkDTO(
        idVotacion: widget.idVotacion,
        idParticipante: 0,
        idUsuario: SessionManager.idUsuario ?? 0,
        votos: [
          VotoSimple(
            idProyecto: widget.idProyecto,
            puntuacion: puntuacionFinal,
            comentario: _comentarioController.text.isNotEmpty ? _comentarioController.text : null,
          )
        ],
      ));
      _lanzarAnimacionExito();
    } catch (e) {
      if (mounted) {
        mostrarAlerta(context, 'No se pudo registrar el voto. Verifica tu conexión e inténtalo de nuevo.\n\nDetalle: $e', esError: true);
      }
      setState(() => _enviando = false);
    }
  }

  // Estilo Base de las Tarjetas
  BoxDecoration get _glassCard => BoxDecoration(
    color: Colors.white.withOpacity(0.85),
    borderRadius: BorderRadius.circular(24),
    border: Border.all(color: Colors.white, width: 2),
    boxShadow: [BoxShadow(color: const Color(0xFF111827).withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 8))],
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.6),
                border: const Border(bottom: BorderSide(color: Color(0xFFE5E7EB), width: 1)),
              ),
            ),
          ),
        ),
        leadingWidth: 80,
        leading: Padding(
          padding: const EdgeInsets.only(left: 24.0, top: 8, bottom: 8),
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
        title: Text('Evaluación de Proyecto', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800, color: const Color(0xFF111827))),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          _buildDynamicBackground(),
          SafeArea(
            child: _cargandoSesiones
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF10B981), strokeWidth: 3))
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200), // Ancho máximo
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(32, 32, 32, 32),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ─── LADO IZQUIERDO: PERFIL DEL PROYECTO ──────────────────
                            Expanded(
                              flex: 4,
                              child: Container(
                                decoration: _glassCard,
                                clipBehavior: Clip.antiAlias,
                                child: SingleChildScrollView(
                                  physics: const BouncingScrollPhysics(),
                                  child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AspectRatio(
                                      aspectRatio: 16 / 9,
                                      child: widget.imagenUrl != null && widget.imagenUrl!.isNotEmpty
                                          ? Image.network(widget.imagenUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _buildPlaceholderImagen())
                                          : _buildPlaceholderImagen(),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                            decoration: BoxDecoration(color: const Color(0xFFEEF2FF), borderRadius: BorderRadius.circular(100), border: Border.all(color: const Color(0xFFC7D2FE))),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(Icons.rocket_launch_rounded, color: Color(0xFF6366F1), size: 12),
                                                const SizedBox(width: 6),
                                                Text('Candidato', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: const Color(0xFF6366F1))),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          Text(widget.tituloProyecto, style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A), letterSpacing: -0.5, height: 1.2)),
                                          const SizedBox(height: 20),
                                          Row(
                                            children: [
                                              const Icon(Icons.subject_rounded, size: 16, color: Color(0xFF64748B)),
                                              const SizedBox(width: 8),
                                              Text('Descripción', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF64748B))),
                                            ],
                                          ),
                                          const SizedBox(height: 12),
                                          Text(widget.descripcionProyecto, style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF334155), height: 1.6)),
                                          // ─── ARCHIVOS ADJUNTOS ────────────────────────────
                                          if (widget.archivos.isNotEmpty) ...[
                                            const SizedBox(height: 24),
                                            Row(
                                              children: [
                                                const Icon(Icons.attach_file_rounded, size: 16, color: Color(0xFF64748B)),
                                                const SizedBox(width: 8),
                                                Text('Archivos adjuntos', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF64748B))),
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                                  decoration: BoxDecoration(color: const Color(0xFFEEF2FF), borderRadius: BorderRadius.circular(100)),
                                                  child: Text('${widget.archivos.length}', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: const Color(0xFF6366F1))),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 10),
                                            ...widget.archivos.map((archivo) {
                                              final String nombre = archivo['nombre'] ?? 'Archivo';
                                              final String url = archivo['url'] ?? '';
                                              final String ext = nombre.contains('.') ? nombre.split('.').last.toLowerCase() : '';

                                              IconData icono;
                                              Color iconColor;
                                              switch (ext) {
                                                case 'pdf': icono = Icons.picture_as_pdf_rounded; iconColor = const Color(0xFFEF4444);
                                                case 'doc' || 'docx': icono = Icons.description_rounded; iconColor = const Color(0xFF3B82F6);
                                                case 'xls' || 'xlsx': icono = Icons.table_chart_rounded; iconColor = const Color(0xFF10B981);
                                                case 'ppt' || 'pptx': icono = Icons.slideshow_rounded; iconColor = const Color(0xFFF97316);
                                                case 'zip' || 'rar' || '7z' || 'tar' || 'gz': icono = Icons.folder_zip_rounded; iconColor = const Color(0xFFF59E0B);
                                                case 'jpg' || 'jpeg' || 'png' || 'gif' || 'webp': icono = Icons.image_rounded; iconColor = const Color(0xFF8B5CF6);
                                                case 'mp4' || 'mov' || 'avi' || 'mkv' || 'webm': icono = Icons.videocam_rounded; iconColor = const Color(0xFFEC4899);
                                                case 'mp3' || 'wav' || 'ogg' || 'aac' || 'flac': icono = Icons.audiotrack_rounded; iconColor = const Color(0xFF06B6D4);
                                                default: icono = Icons.insert_drive_file_rounded; iconColor = const Color(0xFF6366F1);
                                              }

                                              return Padding(
                                                padding: const EdgeInsets.only(bottom: 8),
                                                child: InkWell(
                                                  onTap: () async {
                                                    if (url.isEmpty) return;
                                                    final downloadUrl = url.contains('?')
                                                        ? '$url&download=${Uri.encodeComponent(nombre)}'
                                                        : '$url?download=${Uri.encodeComponent(nombre)}';
                                                    final uri = Uri.parse(downloadUrl);
                                                    if (await canLaunchUrl(uri)) {
                                                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                                                    }
                                                  },
                                                  borderRadius: BorderRadius.circular(12),
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                                    decoration: BoxDecoration(
                                                      color: const Color(0xFFF8FAFC),
                                                      borderRadius: BorderRadius.circular(12),
                                                      border: Border.all(color: const Color(0xFFE2E8F0)),
                                                    ),
                                                    child: Row(
                                                      children: [
                                                        Container(
                                                          padding: const EdgeInsets.all(7),
                                                          decoration: BoxDecoration(color: iconColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                                                          child: Icon(icono, color: iconColor, size: 16),
                                                        ),
                                                        const SizedBox(width: 10),
                                                        Expanded(
                                                          child: Text(
                                                            nombre,
                                                            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: const Color(0xFF334155)),
                                                            maxLines: 1,
                                                            overflow: TextOverflow.ellipsis,
                                                          ),
                                                        ),
                                                        const SizedBox(width: 8),
                                                        const Icon(Icons.download_rounded, size: 16, color: Color(0xFF94A3B8)),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              );
                                            }),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                ),
                              ),
                            ),
                            
                            const SizedBox(width: 32),

                            // ─── LADO DERECHO: HERRAMIENTAS DE VOTACIÓN ────────────────
                            Expanded(
                              flex: 6,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // 1. Tarjeta de Votación
                                  Container(
                                    padding: const EdgeInsets.all(28),
                                    decoration: _glassCard,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(10),
                                              decoration: BoxDecoration(color: const Color(0xFFF0FDFA), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFCCFBF1))),
                                              child: const Icon(Icons.tune_rounded, size: 18, color: Color(0xFF0D9488)),
                                            ),
                                            const SizedBox(width: 14),
                                            Text(
                                              _obtenerMecanicaActual() == 'RANKING' ? 'Selección de Podio'
                                                  : _obtenerMecanicaActual() == 'MULTICRITERIO' ? 'Evaluación por Criterios'
                                                  : 'Calificación General',
                                              style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A)),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 20),
                                        _buildMecanicaVotacion(_obtenerMecanicaActual()),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 14),

                                  // 2. Comentario (se expande para llenar el espacio sobrante)
                                  Expanded(
                                    child: TextFormField(
                                      controller: _comentarioController,
                                      maxLines: null,
                                      minLines: null,
                                      expands: true,
                                      textAlignVertical: TextAlignVertical.top,
                                      style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF0F172A)),
                                      decoration: InputDecoration(
                                        hintText: _comentariosObligatorios ? 'Añadir feedback constructivo (obligatorio)...' : 'Añadir feedback constructivo (opcional)...',
                                        hintStyle: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 14),
                                        filled: true,
                                        fillColor: Colors.white.withOpacity(0.85),
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: _comentariosObligatorios ? const Color(0xFFFCA5A5) : const Color(0xFFE2E8F0), width: 1.5)),
                                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: _comentariosObligatorios ? const Color(0xFFFCA5A5) : const Color(0xFFE2E8F0), width: 1.5)),
                                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: _comentariosObligatorios ? const Color(0xFFEF4444) : const Color(0xFF10B981), width: 2)),
                                        contentPadding: const EdgeInsets.all(20),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),

                                  // 3. Botón de Envío Animado y Moderno
                                  GestureDetector(
                                    onTapDown: _enviando ? null : (_) => setState(() => _isBotonPresionado = true),
                                    onTapUp: _enviando ? null : (_) {
                                      setState(() => _isBotonPresionado = false);
                                      _enviarVoto();
                                    },
                                    onTapCancel: _enviando ? null : () => setState(() => _isBotonPresionado = false),
                                    child: AnimatedScale(
                                      scale: _isBotonPresionado ? 0.96 : 1.0,
                                      duration: const Duration(milliseconds: 150),
                                      curve: Curves.easeOutBack,
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 300),
                                        curve: Curves.easeInOut,
                                        height: 56,
                                        decoration: BoxDecoration(
                                          gradient: _enviando 
                                              ? const LinearGradient(colors: [Color(0xFF94A3B8), Color(0xFF64748B)])
                                              : const LinearGradient(colors: [Color(0xFF34D399), Color(0xFF059669)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                                          borderRadius: BorderRadius.circular(_enviando ? 28 : 16),
                                          boxShadow: _enviando ? [] : [
                                            BoxShadow(
                                              color: const Color(0xFF10B981).withOpacity(0.4), 
                                              blurRadius: 20, 
                                              offset: const Offset(0, 8)
                                            )
                                          ],
                                        ),
                                        child: Center(
                                          child: AnimatedSwitcher(
                                            duration: const Duration(milliseconds: 250),
                                            transitionBuilder: (Widget child, Animation<double> animation) {
                                              return ScaleTransition(scale: animation, child: FadeTransition(opacity: animation, child: child));
                                            },
                                            child: _enviando
                                                ? const SizedBox(
                                                    key: ValueKey('loading'),
                                                    height: 24, 
                                                    width: 24, 
                                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5)
                                                  )
                                                : Row(
                                                    key: const ValueKey('text'),
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      const Icon(Icons.send_rounded, size: 20, color: Colors.white),
                                                      const SizedBox(width: 10),
                                                      Text(
                                                        'Enviar Evaluación',
                                                        style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 0.3),
                                                      ),
                                                    ],
                                                  ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.lock_outline_rounded, size: 12, color: Color(0xFF94A3B8)),
                                      const SizedBox(width: 6),
                                      Text('Votación cifrada y anónima.', style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF94A3B8), fontWeight: FontWeight.w500)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
          
          // ─── EFECTO WOW DE ÉXITO (Overlay) ───────────────────────────────────
          if (_mostrarExito)
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  color: Colors.white.withOpacity(0.5),
                  child: Center(
                    child: ScaleTransition(
                      scale: CurvedAnimation(parent: _successController, curve: Curves.elasticOut),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(40),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(colors: [Color(0xFF34D399), Color(0xFF059669)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                              boxShadow: [BoxShadow(color: const Color(0xFF10B981).withOpacity(0.5), blurRadius: 40, spreadRadius: 10, offset: const Offset(0, 10))],
                            ),
                            child: const Icon(Icons.check_rounded, size: 80, color: Colors.white),
                          ),
                          const SizedBox(height: 32),
                          FadeTransition(
                            opacity: CurvedAnimation(parent: _successController, curve: const Interval(0.5, 1.0)),
                            child: Text('¡Voto Registrado!', style: GoogleFonts.inter(fontSize: 28, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A), letterSpacing: -0.5)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderImagen() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xFFE0E7FF), Color(0xFFF1F5F9)],
        )
      ),
      child: Center(
        child: Icon(Icons.image_not_supported_outlined, size: 48, color: const Color(0xFF94A3B8).withOpacity(0.5)),
      ),
    );
  }

  Widget _buildDynamicBackground() {
    return AnimatedBuilder(
      animation: _bgController,
      builder: (context, child) {
        return Stack(
          children: [
            Positioned(
              top: -50 + (_orb1Animation.value.dy * 100), right: -100 + (_orb1Animation.value.dx * 100),
              child: Container(width: 600, height: 600, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF6366F1).withOpacity(0.06))),
            ),
            Positioned(
              bottom: -150 + (_orb2Animation.value.dy * 100), left: -50 + (_orb2Animation.value.dx * 100),
              child: Container(width: 500, height: 500, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF14B8A6).withOpacity(0.06))),
            ),
            BackdropFilter(filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80), child: Container(color: Colors.transparent)),
          ],
        );
      },
    );
  }

  // ─── MECÁNICAS DE VOTACIÓN ─────────────────────────────────────────────────

  Widget _buildMecanicaVotacion(String mecanica) {
    if (mecanica == 'REPARTO') return _buildSelectorReparto();
    if (mecanica == 'RANKING') return _buildSelectorRanking();
    if (mecanica == 'MULTICRITERIO') return _buildSelectorMulticriterio();
    return _buildSelectorNumerico();
  }

  Widget _buildSelectorNumerico() {
    Color noteColor(int nota, bool seleccionado) {
      if (!seleccionado) return Colors.white;
      if (nota <= 4) return const Color(0xFFEF4444); 
      if (nota <= 7) return const Color(0xFFF59E0B); 
      if (nota <= 9) return const Color(0xFF10B981); 
      return const Color(0xFF6366F1); 
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Uso de SizedBox de altura fija para evitar que la interfaz salte
        SizedBox(
          height: 48,
          child: _puntuacionSeleccionada > 0 
            ? Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 18),
                      const SizedBox(width: 8),
                      Text('Calificación elegida: ', style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF64748B))),
                      Text('$_puntuacionSeleccionada / 10', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A))),
                    ],
                  ),
                ),
              )
            : Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Selecciona una puntuación del 1 al 10:', 
                  style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF64748B))
                ),
              ),
        ),
        
        const SizedBox(height: 16),
        
        // Magia: Row envuelto en FittedBox para escalar siempre a una línea
        SizedBox(
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              children: List.generate(10, (index) {
                final int nota = index + 1;
                final bool seleccionado = _puntuacionSeleccionada == nota;
                final Color bg = noteColor(nota, seleccionado);
                
                return Padding(
                  padding: EdgeInsets.only(right: index < 9 ? 10.0 : 0.0),
                  child: GestureDetector(
                    onTap: () => setState(() => _puntuacionSeleccionada = seleccionado ? 0 : nota),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 56, 
                      height: 56,
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: seleccionado ? bg : const Color(0xFFE2E8F0),
                          width: 1.5,
                        ),
                        boxShadow: seleccionado
                            ? [BoxShadow(color: bg.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 4))]
                            : [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 4, offset: const Offset(0, 2))],
                      ),
                      child: Center(
                        child: Text(
                          '$nota',
                          style: GoogleFonts.inter(
                            fontSize: 22,
                            fontWeight: seleccionado ? FontWeight.w800 : FontWeight.w600,
                            color: seleccionado ? Colors.white : const Color(0xFF475569),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSelectorReparto() {
    double puntosMaximos = 100.0;
    final s = _sesionesVotacion.firstWhere((v) => v['id'] == widget.idVotacion, orElse: () => null);
    if (s != null && s['puntosMaximos'] != null) {
      puntosMaximos = (s['puntosMaximos'] as num).toDouble();
    }

    double restantes = puntosMaximos - _puntosGastadosAnteriormente - _puntosReparto;
    final bool sinPuntos = restantes < 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: sinPuntos ? const Color(0xFFFEF2F2) : const Color(0xFFF0FDFA),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: sinPuntos ? const Color(0xFFFECACA) : const Color(0xFFCCFBF1), width: 1.5),
          ),
          child: Row(
            children: [
              Icon(
                sinPuntos ? Icons.warning_amber_rounded : Icons.account_balance_wallet_rounded,
                size: 20,
                color: sinPuntos ? const Color(0xFFEF4444) : const Color(0xFF0D9488),
              ),
              const SizedBox(width: 12),
              Text(
                'Presupuesto restante: ${restantes.toInt()} / ${puntosMaximos.toInt()} pts',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: sinPuntos ? const Color(0xFFDC2626) : const Color(0xFF0F766E),
                ),
              ),
            ],
          ),
        ),
        if (_puntosGastadosAnteriormente > 0)
          Padding(
            padding: const EdgeInsets.only(top: 12, left: 4),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, size: 14, color: Color(0xFF64748B)),
                const SizedBox(width: 6),
                Text(
                  'Ya invertiste ${_puntosGastadosAnteriormente.toInt()} pts en otros proyectos.',
                  style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 13, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        const SizedBox(height: 24),
        TextFormField(
          controller: _repartoController,
          keyboardType: TextInputType.number,
          style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: const Color(0xFF0F172A)),
          decoration: InputDecoration(
            labelText: 'Puntos a invertir en este proyecto',
            labelStyle: GoogleFonts.inter(color: const Color(0xFF64748B)),
            prefixIcon: const Icon(Icons.toll_rounded, size: 20, color: Color(0xFF94A3B8)),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE2E8F0), width: 1.5)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE2E8F0), width: 1.5)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF0D9488), width: 2)),
          ),
          onChanged: (val) {
            setState(() => _puntosReparto = double.tryParse(val) ?? 0.0);
          },
        ),
      ],
    );
  }

  Widget _buildSelectorRanking() {
    final bool usado1 = _puntuacionesEmitidasRanking.contains(10.0);
    final bool usado2 = _puntuacionesEmitidasRanking.contains(5.0);
    final bool usado3 = _puntuacionesEmitidasRanking.contains(3.0);
    int restantes = 3 - _puntuacionesEmitidasRanking.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: restantes > 0 ? const Color(0xFFFFFBEB) : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: restantes > 0 ? const Color(0xFFFDE68A) : const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Icon(Icons.emoji_events_rounded, size: 18, color: restantes > 0 ? const Color(0xFFD97706) : const Color(0xFF94A3B8)),
              const SizedBox(width: 10),
              Text(
                'Te quedan $restantes posiciones por asignar en el podio.',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: restantes > 0 ? const Color(0xFFB45309) : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _podiumChip(1, 'Oro', '1er Lugar • 10 pts', Icons.looks_one_rounded, usado1, const Color(0xFFF59E0B)),
            _podiumChip(2, 'Plata', '2do Lugar • 5 pts', Icons.looks_two_rounded, usado2, const Color(0xFF94A3B8)), 
            _podiumChip(3, 'Bronce', '3er Lugar • 3 pts', Icons.looks_3_rounded, usado3, const Color(0xFFB45309)), 
          ],
        ),
      ],
    );
  }

  Widget _podiumChip(int pos, String label, String subtitle, IconData icon, bool usado, Color color) {
    final bool seleccionado = _posicionRanking == pos;

    return GestureDetector(
      onTap: usado ? null : () => setState(() => _posicionRanking = seleccionado ? null : pos),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 200, 
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: usado
              ? const Color(0xFFF8FAFC)
              : seleccionado
                  ? color
                  : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: usado ? const Color(0xFFF1F5F9) : (seleccionado ? color : const Color(0xFFE2E8F0)),
            width: 1.5,
          ),
          boxShadow: seleccionado
              ? [BoxShadow(color: color.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 6))]
              : [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, size: 28, color: usado ? const Color(0xFFCBD5E1) : (seleccionado ? Colors.white : color)),
                if (usado)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(6)),
                    child: Text('USADO', style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w800, color: const Color(0xFF64748B))),
                  )
              ],
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: usado ? const Color(0xFFCBD5E1) : (seleccionado ? Colors.white : const Color(0xFF0F172A)),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: GoogleFonts.inter(
                fontSize: 12, 
                fontWeight: FontWeight.w500,
                color: usado ? const Color(0xFFE2E8F0) : (seleccionado ? Colors.white.withOpacity(0.9) : const Color(0xFF64748B))
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectorMulticriterio() {
    if (_criteriosMulticriterio.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 20),
          child: CircularProgressIndicator(color: Color(0xFF6366F1), strokeWidth: 2),
        ),
      );
    }

    Color noteColor(int nota, bool seleccionado) {
      if (!seleccionado) return Colors.white;
      if (nota <= 4) return const Color(0xFFEF4444);
      if (nota <= 7) return const Color(0xFFF59E0B);
      if (nota <= 9) return const Color(0xFF10B981);
      return const Color(0xFF6366F1);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFEEF2FF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE0E7FF)),
          ),
          child: Row(
            children: [
              const Icon(Icons.calculate_rounded, color: Color(0xFF6366F1), size: 18),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Puntúa del 1 al 10 cada criterio. El sistema calculará el promedio ponderado.',
                  style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFF4F46E5)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ..._criteriosMulticriterio.map((c) {
          final int? seleccionado = _notasMulticriterio[c.idCriterio]?.toInt();
          return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        c.nombre,
                        style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14, color: const Color(0xFF0F172A)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(color: const Color(0xFFEEF2FF), borderRadius: BorderRadius.circular(20)),
                      child: Text(
                        'Peso: ${(c.peso * 100).toStringAsFixed(0)}%',
                        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF6366F1)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      children: List.generate(10, (index) {
                        final int nota = index + 1;
                        final bool isSelected = seleccionado == nota;
                        final Color bg = noteColor(nota, isSelected);
                        return Padding(
                          padding: EdgeInsets.only(right: index < 9 ? 8.0 : 0.0),
                          child: GestureDetector(
                            onTap: () => setState(() {
                              if (isSelected) {
                                _notasMulticriterio.remove(c.idCriterio);
                              } else {
                                _notasMulticriterio[c.idCriterio] = nota.toDouble();
                              }
                            }),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: bg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected ? bg : const Color(0xFFE2E8F0),
                                  width: 1.5,
                                ),
                                boxShadow: isSelected
                                    ? [BoxShadow(color: bg.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 4))]
                                    : [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 4, offset: const Offset(0, 2))],
                              ),
                              child: Center(
                                child: Text(
                                  '$nota',
                                  style: GoogleFonts.inter(
                                    fontSize: 18,
                                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                    color: isSelected ? Colors.white : const Color(0xFF475569),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}