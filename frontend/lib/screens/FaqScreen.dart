import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

const _kIndigo   = Color(0xFF6366F1);
const _kIndigoDk = Color(0xFF4F46E5);
const _kViolet   = Color(0xFF8B5CF6);
const _kPink     = Color(0xFFEC4899);
const _kTeal     = Color(0xFF2DD4BF);

// ─── Modelo ───────────────────────────────────────────────────────────────────

class _Faq {
  final String pregunta;
  final String respuesta;
  final IconData icono;
  final String categoria;
  const _Faq(this.pregunta, this.respuesta, this.icono, this.categoria);
}

const _faqs = [
  // ── Primeros pasos ──
  _Faq('¿Qué es Votify?',
      'Votify es una plataforma de gestión de votaciones y eventos. Los organizadores crean eventos, configuran categorías de votación y gestionan participantes. Los participantes registran proyectos y reciben evaluaciones del jurado y del público.',
      Icons.bolt_rounded, 'Inicio'),
  _Faq('¿Cómo puedo unirme a un evento?',
      'En la pestaña "Disponibles" verás los eventos activos. Pulsa el icono de persona (verde) para unirte como público, o el icono de caja azul para registrar tu proyecto. Solo puedes unirte si el evento no está finalizado.',
      Icons.group_add_rounded, 'Inicio'),

  // ── Roles ──
  _Faq('¿Cuáles son los roles disponibles?',
      'Hay cuatro roles: Organizador (crea y gestiona el evento), Jurado (evalúa proyectos en votaciones expertas), Participante (registra proyectos y recibe feedback) y Público (vota en categorías populares).',
      Icons.badge_rounded, 'Roles'),
  _Faq('¿Cómo puedo editar mi perfil?',
      'Pulsa tu avatar en la esquina superior derecha. Desde ahí puedes cambiar nombre, contraseña y foto. Los cambios se guardan al pulsar "Guardar Cambios".',
      Icons.manage_accounts_rounded, 'Roles'),

  // ── Votación ──
  _Faq('¿Cómo funciona el sistema de votación?',
      'Votify soporta cuatro mecánicas: Estándar (1–10), Reparto (distribuir puntos), Ranking (ordenar proyectos) y Multicriterio (criterios ponderados). El organizador elige la mecánica al crear cada categoría.',
      Icons.how_to_vote_rounded, 'Votación'),
  _Faq('¿Puedo votar por mi propio proyecto?',
      'Depende de la configuración del evento. Si el autovoto está desactivado, verás "Bloqueado" al intentar votar por tu propio proyecto.',
      Icons.block_rounded, 'Votación'),
  _Faq('¿Cómo se calculan los premios?',
      'Los premios los configura el organizador en cada categoría: nombre, posición y cuantía opcional. Se asignan automáticamente según el ranking final, o manualmente si el organizador interviene.',
      Icons.workspace_premium_rounded, 'Votación'),

  // ── Resultados ──
  _Faq('¿Cuándo puedo ver el ranking?',
      'El organizador puede ver el ranking en cualquier momento desde el icono de trofeo. Participantes y público lo verán cuando el evento esté finalizado.',
      Icons.emoji_events_rounded, 'Resultados'),
  _Faq('¿Qué es la asignación manual de ganadores?',
      'Antes de cerrar el evento, el organizador o el jurado pueden sobreescribir el ranking automático y asignar ganadores manualmente. También es posible revertirlo y volver al ranking automático.',
      Icons.edit_note_rounded, 'Resultados'),

  // ── Soporte ──
  _Faq('¿Qué hago si el sistema da error al cargar?',
      'Comprueba tu conexión a internet y que el servidor esté disponible. Pulsa "Reintentar" para volver a cargar. Si persiste, contacta con el administrador del sistema.',
      Icons.wifi_off_rounded, 'Soporte'),
];

// ─── Categorías ───────────────────────────────────────────────────────────────

class _Cat {
  final String label;
  final IconData? icon;
  final Color color;
  const _Cat(this.label, this.icon, this.color);
}

const _cats = [
  _Cat('Todo',       null,                         _kIndigo),
  _Cat('Inicio',     Icons.rocket_launch_rounded,  Color(0xFF0EA5E9)),
  _Cat('Roles',      Icons.badge_rounded,           _kViolet),
  _Cat('Votación',   Icons.how_to_vote_rounded,     _kIndigo),
  _Cat('Resultados', Icons.emoji_events_rounded,    Color(0xFFD97706)),
  _Cat('Soporte',    Icons.support_agent_rounded,   _kPink),
];

// ─── Screen ───────────────────────────────────────────────────────────────────

class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});
  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> with TickerProviderStateMixin {
  late final AnimationController _bgCtrl;
  String _catActiva = 'Todo';

  List<_Faq> get _faqsFiltradas =>
      _catActiva == 'Todo' ? _faqs : _faqs.where((f) => f.categoria == _catActiva).toList();

  @override
  void initState() {
    super.initState();
    _bgCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 18))..repeat();
  }

  @override
  void dispose() { _bgCtrl.dispose(); super.dispose(); }

  // ── Fondo animado ──────────────────────────────────────────────────────────
  Widget _buildBg() => AnimatedBuilder(
    animation: _bgCtrl,
    builder: (_, __) {
      final t = _bgCtrl.value * 2 * math.pi;
      return Stack(children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFFEEF2FF), Color(0xFFF5F0FF), Color(0xFFFDF4FF), Color(0xFFEEF2FF)],
              stops: [0.0, 0.35, 0.65, 1.0],
            ),
          ),
        ),
        Positioned(top: -90 + math.sin(t) * 30, right: -50 + math.cos(t * .7) * 20,
            child: _orb(260, _kIndigo, 0.16)),
        Positioned(top: 320 + math.sin(t * 1.3) * 40, left: -80 + math.cos(t * .9) * 25,
            child: _orb(200, _kViolet, 0.13)),
        Positioned(bottom: 120 + math.cos(t * .8) * 35, right: 30 + math.sin(t * 1.1) * 20,
            child: _orb(170, _kPink, 0.11)),
        Positioned(bottom: -40 + math.sin(t * .6) * 20, left: 50 + math.cos(t) * 15,
            child: _orb(150, _kTeal, 0.09)),
      ]);
    },
  );

  Widget _orb(double size, Color color, double opacity) => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(colors: [
        color.withAlpha((opacity * 255).round()), color.withAlpha(0),
      ]),
    ),
  );

  // ── Cabecera (título directo, sin banner pesado) ──────────────────────────
  Widget _buildHeader() {
    final activos = _faqsFiltradas.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Preguntas\nFrecuentes',
              style: GoogleFonts.inter(
                fontSize: 36, fontWeight: FontWeight.w900,
                color: const Color(0xFF111827), letterSpacing: -1.2, height: 1.05,
              )).animate().fadeIn(duration: 600.ms).slideY(begin: -0.1, duration: 600.ms, curve: Curves.easeOutCubic),
          const SizedBox(height: 8),
          Text('$activos pregunta${activos != 1 ? 's' : ''} · ${_catActiva == 'Todo' ? 'todas las categorías' : _catActiva.toLowerCase()}',
              style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF6B7280), fontWeight: FontWeight.w500))
              .animate().fadeIn(duration: 500.ms, delay: 100.ms),
        ],
      ),
    );
  }

  // ── Pills de categoría ────────────────────────────────────────────────────
  Widget _buildCategoryPills() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: _cats.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (ctx, i) {
          final cat = _cats[i];
          final selected = _catActiva == cat.label;
          final count = cat.label == 'Todo'
              ? _faqs.length
              : _faqs.where((f) => f.categoria == cat.label).length;

          return GestureDetector(
            onTap: () => setState(() => _catActiva = cat.label),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
              decoration: BoxDecoration(
                gradient: selected
                    ? LinearGradient(colors: [cat.color, _kViolet],
                        begin: Alignment.centerLeft, end: Alignment.centerRight)
                    : null,
                color: selected ? null : Colors.white.withAlpha(180),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(
                  color: selected ? cat.color.withAlpha(80) : Colors.white.withAlpha(120),
                  width: 1.2,
                ),
                boxShadow: selected
                    ? [BoxShadow(color: cat.color.withAlpha(60), blurRadius: 12, offset: const Offset(0, 3))]
                    : null,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(100),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: selected ? 0 : 8, sigmaY: selected ? 0 : 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (cat.icon != null) ...[
                        Icon(cat.icon, size: 13,
                            color: selected ? Colors.white : const Color(0xFF6B7280)),
                        const SizedBox(width: 5),
                      ],
                      Text(cat.label,
                          style: GoogleFonts.inter(
                            fontSize: 12, fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : const Color(0xFF4B5563),
                          )),
                      const SizedBox(width: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: selected
                              ? Colors.white.withAlpha(50)
                              : const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text('$count',
                            style: GoogleFonts.inter(
                              fontSize: 10, fontWeight: FontWeight.w700,
                              color: selected ? Colors.white : const Color(0xFF9CA3AF),
                            )),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ).animate(delay: (i * 50 + 300).ms).fadeIn(duration: 400.ms).slideX(begin: 0.1, duration: 400.ms, curve: Curves.easeOut);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtradas = _faqsFiltradas;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(160),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withAlpha(100)),
                ),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: Color(0xFF374151)),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(child: _buildBg()),
          CustomScrollView(
            slivers: [
              const SliverToBoxAdapter(child: SizedBox(height: 96)),
              SliverToBoxAdapter(child: _buildHeader()),
              const SliverToBoxAdapter(child: SizedBox(height: 20)),
              SliverToBoxAdapter(child: _buildCategoryPills()),
              const SliverToBoxAdapter(child: SizedBox(height: 18)),

              // Lista filtrada — key cambia para re-animar al filtrar
              SliverList(
                key: ValueKey(_catActiva),
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: _FaqCard(faq: filtradas[i], index: i),
                  ),
                  childCount: filtradas.length,
                ),
              ),

              // Estado vacío (no debería ocurrir pero por si acaso)
              if (filtradas.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 60),
                    child: Center(
                      child: Column(children: [
                        Icon(Icons.search_off_rounded, size: 40, color: _kIndigo.withAlpha(100)),
                        const SizedBox(height: 12),
                        Text('Sin resultados para "$_catActiva"',
                            style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF6B7280))),
                      ]),
                    ),
                  ),
                ),

              // Footer
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(130),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white.withAlpha(120)),
                        ),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(Icons.mail_outline_rounded, size: 14, color: _kIndigo.withAlpha(180)),
                          const SizedBox(width: 8),
                          Text('¿No encuentras lo que buscas? Contacta con el administrador.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF6B7280))),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Card de pregunta ─────────────────────────────────────────────────────────

class _FaqCard extends StatefulWidget {
  final _Faq faq;
  final int index;
  const _FaqCard({required this.faq, required this.index});
  @override
  State<_FaqCard> createState() => _FaqCardState();
}

class _FaqCardState extends State<_FaqCard> with SingleTickerProviderStateMixin {
  bool _open = false;
  late final AnimationController _chevronCtrl;

  @override
  void initState() {
    super.initState();
    _chevronCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  }

  @override
  void dispose() { _chevronCtrl.dispose(); super.dispose(); }

  void _toggle() {
    setState(() => _open = !_open);
    _open ? _chevronCtrl.forward() : _chevronCtrl.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: _open ? Colors.white.withAlpha(235) : Colors.white.withAlpha(195),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _open ? _kIndigo.withAlpha(70) : Colors.white.withAlpha(160),
              width: _open ? 1.5 : 1.0,
            ),
            boxShadow: _open
                ? [BoxShadow(color: _kIndigo.withAlpha(28), blurRadius: 20, offset: const Offset(0, 6))]
                : [BoxShadow(color: Colors.black.withAlpha(8), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _toggle,
              borderRadius: BorderRadius.circular(20),
              splashColor: _kIndigo.withAlpha(12),
              highlightColor: _kIndigo.withAlpha(6),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Badge con icono/número
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          width: 36, height: 36,
                          decoration: BoxDecoration(
                            gradient: _open
                                ? const LinearGradient(
                                    colors: [_kIndigoDk, _kViolet],
                                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                                  )
                                : LinearGradient(colors: [
                                    const Color(0xFFE5E7EB), const Color(0xFFF3F4F6)]),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Center(
                            child: _open
                                ? Icon(widget.faq.icono, size: 17, color: Colors.white)
                                : Text('${widget.index + 1}',
                                    style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700,
                                        color: const Color(0xFF6B7280))),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(widget.faq.pregunta,
                              style: GoogleFonts.inter(
                                fontSize: 14, fontWeight: FontWeight.w600, height: 1.35,
                                color: _open ? const Color(0xFF111827) : const Color(0xFF374151),
                              )),
                        ),
                        const SizedBox(width: 8),
                        RotationTransition(
                          turns: Tween(begin: 0.0, end: 0.5).animate(
                              CurvedAnimation(parent: _chevronCtrl, curve: Curves.easeOutCubic)),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 280),
                            width: 28, height: 28,
                            decoration: BoxDecoration(
                              color: _open ? _kIndigo.withAlpha(18) : const Color(0xFFF3F4F6),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.keyboard_arrow_down_rounded, size: 18,
                                color: _open ? _kIndigo : const Color(0xFF9CA3AF)),
                          ),
                        ),
                      ],
                    ),

                    // Respuesta expandible
                    AnimatedSize(
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOutCubic,
                      child: _open
                          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              const SizedBox(height: 14),
                              Container(
                                height: 1,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(colors: [
                                    _kIndigo.withAlpha(80), _kViolet.withAlpha(50), Colors.transparent,
                                  ]),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Container(
                                  width: 3,
                                  constraints: const BoxConstraints(minHeight: 20),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter, end: Alignment.bottomCenter,
                                      colors: [_kPink, _kIndigo, _kTeal],
                                    ),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(widget.faq.respuesta,
                                      style: GoogleFonts.inter(
                                          fontSize: 13.5, color: const Color(0xFF4B5563), height: 1.65))
                                      .animate()
                                      .fadeIn(duration: 300.ms)
                                      .slideY(begin: 0.06, duration: 300.ms, curve: Curves.easeOut),
                                ),
                              ]),
                            ])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    )
        .animate(delay: (widget.index * 60).ms)
        .fadeIn(duration: 450.ms, curve: Curves.easeOut)
        .slideY(begin: 0.15, duration: 450.ms, curve: Curves.easeOutCubic);
  }
}
