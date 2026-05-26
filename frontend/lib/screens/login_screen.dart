import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/session_manager.dart';
import '../services/auth_service.dart';
import 'home_page.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthService();

  bool _isLoading = false;
  String? _errorMessage;
  bool _obscurePassword = true;

  late AnimationController _entranceController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // Un solo controller comparte la animación del fondo Y del logo (igual que home_page)
  late AnimationController _bgController;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOutQuart),
    );
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOutQuart),
    );
    _entranceController.forward();

    // 6 s por ciclo — el fondo se mueve de forma claramente visible
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _entranceController.dispose();
    _bgController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() { _isLoading = true; _errorMessage = null; });
      try {
        final response = await _authService.login(
          _emailController.text,
          _passwordController.text,
        );
        await SessionManager.login(
          response['user']['id'] as int,
          response['user']['name'] as String,
          response['token'] as String,
          avatar: response['user']['avatarUrl'] as String?,
        );
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomePage()),
          );
        }
      } catch (e) {
        setState(() { _errorMessage = e.toString().replaceAll('Exception: ', ''); });
      } finally {
        setState(() { _isLoading = false; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFCCFBF1),
      body: Stack(
        children: [
          // ── Fondo aurora animado turquesa → rosa
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _bgController,
              builder: (_, __) => CustomPaint(
                painter: _AuroraPainter(_bgController.value),
              ),
            ),
          ),

          // ── Card liquid glass
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(36),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 42, sigmaY: 42),
                        child: Container(
                          width: 420,
                          padding: const EdgeInsets.all(40),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.26),
                            borderRadius: BorderRadius.circular(36),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.55),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF2DD4BF).withOpacity(0.20),
                                blurRadius: 60,
                                spreadRadius: -5,
                                offset: const Offset(-8, 20),
                              ),
                              BoxShadow(
                                color: const Color(0xFFEC4899).withOpacity(0.16),
                                blurRadius: 60,
                                spreadRadius: -5,
                                offset: const Offset(8, 20),
                              ),
                            ],
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [

                                // ── Logo: gradiente rotatorio idéntico al home_page
                                Center(
                                  child: Column(
                                    children: [
                                      AnimatedBuilder(
                                        animation: _bgController,
                                        builder: (_, __) {
                                          final angle = _bgController.value * math.pi * 2;
                                          return Container(
                                            padding: const EdgeInsets.all(18),
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: const [
                                                  Color(0xFF2DD4BF),
                                                  Color(0xFFEC4899),
                                                ],
                                                begin: Alignment(math.cos(angle), math.sin(angle)),
                                                end: Alignment(
                                                  math.cos(angle + math.pi),
                                                  math.sin(angle + math.pi),
                                                ),
                                              ),
                                              borderRadius: BorderRadius.circular(22),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: const Color(0xFFEC4899).withOpacity(0.45),
                                                  blurRadius: 24,
                                                  offset: const Offset(0, 8),
                                                ),
                                              ],
                                            ),
                                            child: const Icon(
                                              Icons.how_to_vote_rounded,
                                              color: Colors.white,
                                              size: 38,
                                            ),
                                          );
                                        },
                                      ),
                                      const SizedBox(height: 24),
                                      Text(
                                        'Bienvenido a Votify',
                                        style: GoogleFonts.inter(
                                          fontSize: 26,
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFF111827),
                                          letterSpacing: -0.5,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Inicia sesión para continuar',
                                        style: GoogleFonts.inter(
                                          fontSize: 15,
                                          color: const Color(0xFF374151),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 40),

                                _fieldLabel('Email'),
                                const SizedBox(height: 8),
                                _buildTextField(
                                  controller: _emailController,
                                  hint: 'tu@email.com',
                                  icon: Icons.email_outlined,
                                  keyboardType: TextInputType.emailAddress,
                                  validator: (v) =>
                                      (v?.isEmpty ?? true) ? 'Ingresa tu email' : null,
                                ),
                                const SizedBox(height: 24),

                                _fieldLabel('Contraseña'),
                                const SizedBox(height: 8),
                                _buildTextField(
                                  controller: _passwordController,
                                  hint: '••••••••',
                                  icon: Icons.lock_outline_rounded,
                                  obscureText: _obscurePassword,
                                  validator: (v) =>
                                      (v?.isEmpty ?? true) ? 'Ingresa tu contraseña' : null,
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      size: 18,
                                      color: const Color(0xFF6B7280),
                                    ),
                                    onPressed: () =>
                                        setState(() => _obscurePassword = !_obscurePassword),
                                  ),
                                ),
                                const SizedBox(height: 32),

                                if (_errorMessage != null)
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 24),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.72),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: const Color(0xFFFECACA)),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.error_outline_rounded,
                                          color: Color(0xFFEF4444),
                                          size: 18,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            _errorMessage!,
                                            style: GoogleFonts.inter(
                                              color: const Color(0xFFDC2626),
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                // ── Botón con degradado turquesa → rosa (igual al logo)
                                SizedBox(
                                  width: double.infinity,
                                  height: 54,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [Color(0xFF2DD4BF), Color(0xFFEC4899)],
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                      ),
                                      borderRadius: BorderRadius.circular(100),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFFEC4899).withOpacity(0.42),
                                          blurRadius: 22,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      borderRadius: BorderRadius.circular(100),
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(100),
                                        onTap: _isLoading ? null : _login,
                                        child: Center(
                                          child: _isLoading
                                              ? const SizedBox(
                                                  height: 20,
                                                  width: 20,
                                                  child: CircularProgressIndicator(
                                                    color: Colors.white,
                                                    strokeWidth: 2.5,
                                                  ),
                                                )
                                              : Text(
                                                  'Iniciar Sesión',
                                                  style: GoogleFonts.inter(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 32),

                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '¿No tienes una cuenta?',
                                      style: GoogleFonts.inter(
                                        fontSize: 14,
                                        color: const Color(0xFF374151),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    InkWell(
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => const RegisterScreen(),
                                        ),
                                      ),
                                      borderRadius: BorderRadius.circular(4),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 2,
                                        ),
                                        child: Text(
                                          'Regístrate',
                                          style: GoogleFonts.inter(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: const Color(0xFF0F766E),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 28),
                                Center(
                                  child: Text(
                                    'A Full Stack Mafia product · All rights reserved ©',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      color: const Color(0xFF374151).withOpacity(0.65),
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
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

  Widget _fieldLabel(String text) => Text(
    text,
    style: GoogleFonts.inter(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: const Color(0xFF1F2937),
    ),
  );

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscureText = false,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF111827)),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF9CA3AF)),
        prefixIcon: Icon(icon, size: 20, color: const Color(0xFF6B7280)),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.white.withOpacity(0.68),
        contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.80), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF2DD4BF), width: 2.0),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFFECACA), width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
        ),
      ),
    );
  }
}

// ─── AURORA PAINTER — 4 blobs animados turquesa/rosa/coral/azul ──────────────
//
// Base gradient mint→rose + 4 blobs radiales en movimiento sinusoidal.
// Frecuencias distintas (×1, ×1, ×0.7, ×1.25) para que los colores nunca
// se alineen igual, produciendo un efecto de aurora vivo y orgánico.
class _AuroraPainter extends CustomPainter {
  final double t;
  const _AuroraPainter(this.t);

  void _blob(Canvas canvas, Offset center, double radius, Color color, double opacity) {
    final rect = Rect.fromCenter(center: center, width: radius * 2, height: radius * 2);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withOpacity(opacity), color.withOpacity(0.0)],
        ).createShader(rect),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final a = t * math.pi * 2;

    // Base: degradado suave mint → rose
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFCCFBF1), Color(0xFFFCE7F3)],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Blob turquesa — superior-izquierda, recorre ±30% W y ±22% H
    _blob(
      canvas,
      Offset(w * 0.15 + math.sin(a) * w * 0.30, h * 0.20 + math.cos(a) * h * 0.22),
      w * 0.75,
      const Color(0xFF14B8A6),
      0.65,
    );

    // Blob rosa — inferior-derecha, fase opuesta (π) → siempre lejos del turquesa
    _blob(
      canvas,
      Offset(w * 0.85 + math.sin(a + math.pi) * w * 0.26, h * 0.78 + math.cos(a + math.pi) * h * 0.22),
      w * 0.72,
      const Color(0xFFEC4899),
      0.62,
    );

    // Blob coral — centro, 0.7× frecuencia; mezcla turquesa y rosa cuando se solapa
    _blob(
      canvas,
      Offset(w * 0.50 + math.sin(a * 0.7 + math.pi * 0.6) * w * 0.24, h * 0.50 + math.cos(a * 0.7 + math.pi * 0.6) * h * 0.20),
      w * 0.52,
      const Color(0xFFF43F5E),
      0.42,
    );

    // Blob azul cielo — superior-derecha, 1.25× frecuencia; acento frío que contrasta
    _blob(
      canvas,
      Offset(w * 0.80 + math.sin(a * 1.25 + math.pi * 0.3) * w * 0.18, h * 0.12 + math.cos(a * 1.25 + math.pi * 0.3) * h * 0.20),
      w * 0.42,
      const Color(0xFF38BDF8),
      0.38,
    );
  }

  @override
  bool shouldRepaint(_AuroraPainter old) => old.t != t;
}
