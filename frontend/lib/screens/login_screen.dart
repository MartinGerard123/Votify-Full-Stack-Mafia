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

  // Fondo geométrico: loop continuo, ciclo largo para movimiento sutil y premium
  late AnimationController _bgController;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
    _fadeAnimation  = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOutQuart),
    );
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOutQuart),
    );
    _entranceController.forward();

    // 30 segundos por ciclo — el movimiento es casi imperceptible momento a momento
    // pero al mirarlo unos segundos se nota que está vivo
    _bgController = AnimationController(vsync: this, duration: const Duration(seconds: 30))..repeat();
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
        final response = await _authService.login(_emailController.text, _passwordController.text);
        await SessionManager.login(
          response['user']['id'] as int,
          response['user']['name'] as String,
          response['token'] as String,
          avatar: response['user']['avatarUrl'] as String?,
        );
        if (mounted) {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomePage()));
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
      backgroundColor: const Color(0xFF0FC9C0),
      body: Stack(
        children: [
          // ── Fondo animado: gradiente + triángulos deslizantes
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _bgController,
              builder: (_, __) => CustomPaint(
                painter: _GeometricBgPainter(_bgController.value),
              ),
            ),
          ),

          // ── Formulario: card blanca glassmorphism — idéntica al original
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: Container(
                      width: 420,
                      padding: const EdgeInsets.all(40),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.65),
                        borderRadius: BorderRadius.circular(32),
                        border: Border.all(color: Colors.white.withOpacity(0.8), width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.10),
                            blurRadius: 40,
                            offset: const Offset(0, 16),
                          ),
                        ],
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Center(
                              child: Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(18),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [Color(0xFF2DD4BF), Color(0xFFEC4899)],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF2DD4BF).withOpacity(0.3),
                                          blurRadius: 20,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(Icons.how_to_vote_rounded, color: Colors.white, size: 36),
                                  ),
                                  const SizedBox(height: 24),
                                  Text(
                                    'Bienvenido a Votify',
                                    style: GoogleFonts.inter(
                                      fontSize: 26, fontWeight: FontWeight.w800,
                                      color: const Color(0xFF111827), letterSpacing: -0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Inicia sesión para continuar',
                                    style: GoogleFonts.inter(fontSize: 15, color: const Color(0xFF6B7280)),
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
                              validator: (v) => (v?.isEmpty ?? true) ? 'Ingresa tu email' : null,
                            ),
                            const SizedBox(height: 24),

                            _fieldLabel('Contraseña'),
                            const SizedBox(height: 8),
                            _buildTextField(
                              controller: _passwordController,
                              hint: '••••••••',
                              icon: Icons.lock_outline_rounded,
                              obscureText: _obscurePassword,
                              validator: (v) => (v?.isEmpty ?? true) ? 'Ingresa tu contraseña' : null,
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                  size: 18, color: const Color(0xFF9CA3AF),
                                ),
                                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                              ),
                            ),
                            const SizedBox(height: 32),

                            if (_errorMessage != null)
                              Container(
                                margin: const EdgeInsets.only(bottom: 24),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF2F2).withOpacity(0.9),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: const Color(0xFFFECACA)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.error_outline_rounded, color: Color(0xFFEF4444), size: 18),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        _errorMessage!,
                                        style: GoogleFonts.inter(color: const Color(0xFFDC2626), fontSize: 13, fontWeight: FontWeight.w500),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            SizedBox(
                              width: double.infinity,
                              height: 54,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _login,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF111827),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  elevation: 0,
                                ),
                                child: _isLoading
                                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                                    : Text('Iniciar Sesión', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600)),
                              ),
                            ),
                            const SizedBox(height: 32),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('¿No tienes una cuenta?', style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF6B7280))),
                                const SizedBox(width: 4),
                                InkWell(
                                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
                                  borderRadius: BorderRadius.circular(4),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                    child: Text(
                                      'Regístrate',
                                      style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: const Color(0xFF111827)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 28),
                            Center(
                              child: Text(
                                'A Full Stack Mafia product · All rights reserved ©',
                                style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF9CA3AF)),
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
        ],
      ),
    );
  }

  Widget _fieldLabel(String text) => Text(
    text,
    style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF374151)),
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
        prefixIcon: Icon(icon, size: 20, color: const Color(0xFF9CA3AF)),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.white.withOpacity(0.7),
        contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.8), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF2DD4BF), width: 1.5),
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

// ─── PAINTER GEOMÉTRICO ───────────────────────────────────────────────────────
//
// Replica el estilo de la referencia:
//   • Gradiente diagonal vibrante: teal → azul → violeta → magenta
//   • 4 grandes triángulos planos que se deslizan muy lentamente
//
// El movimiento es deliberadamente sutil — el ojo lo percibe como
// "vivo" sin que sea evidente que gira, igual que en el diseño de referencia.

class _GeometricBgPainter extends CustomPainter {
  final double t; // 0 → 1 continuo (30 s por ciclo)
  const _GeometricBgPainter(this.t);

  // Desplazamiento suave: amplitud pequeña, frecuencia muy baja
  double _dx(double freq, double phase, double amp, double w) =>
      math.sin(t * math.pi * 2 * freq + phase) * w * amp;
  double _dy(double freq, double phase, double amp, double h) =>
      math.cos(t * math.pi * 2 * freq + phase) * h * amp;

  Path _tri(Offset a, Offset b, Offset c) =>
      Path()..moveTo(a.dx, a.dy)..lineTo(b.dx, b.dy)..lineTo(c.dx, c.dy)..close();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // ── 1. Gradiente base (igual que la referencia: teal→azul→violeta→magenta)
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [
            Color(0xFF0ECFBF), // teal vibrante
            Color(0xFF4A8FF5), // azul brillante
            Color(0xFF8B5CF6), // violeta
            Color(0xFFD050EE), // magenta
          ],
          stops: [0.0, 0.33, 0.66, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // ── 2. Triángulo grande superior-izquierda (cyan claro)
    //    Deriva muy lentamente: 4% de W y 3% de H de amplitud
    final dx1 = _dx(0.07, 0.00, 0.04, w);
    final dy1 = _dy(0.07, 0.00, 0.03, h);
    canvas.drawPath(
      _tri(
        Offset(-0.05 * w + dx1, -0.05 * h + dy1),
        Offset(0.52  * w + dx1,  0.02 * h + dy1),
        Offset(0.08  * w + dx1,  0.72 * h + dy1),
      ),
      Paint()..color = const Color(0xFF7AEEE6).withOpacity(0.28),
    );

    // ── 3. Triángulo grande inferior-derecha (lavanda)
    //    Se mueve en sentido contrario al anterior
    final dx2 = _dx(0.06, math.pi, 0.04, w);
    final dy2 = _dy(0.06, math.pi, 0.03, h);
    canvas.drawPath(
      _tri(
        Offset(0.70 * w + dx2, 0.18 * h + dy2),
        Offset(1.10 * w + dx2, 0.60 * h + dy2),
        Offset(0.50 * w + dx2, 1.10 * h + dy2),
      ),
      Paint()..color = const Color(0xFFBE8FFF).withOpacity(0.24),
    );

    // ── 4. Triángulo mediano centro-izquierda (azul claro, más sutil)
    final dx3 = _dx(0.09, math.pi * 0.5, 0.03, w);
    final dy3 = _dy(0.09, math.pi * 0.5, 0.025, h);
    canvas.drawPath(
      _tri(
        Offset(-0.08 * w + dx3, 0.30 * h + dy3),
        Offset(0.35  * w + dx3, 0.05 * h + dy3),
        Offset(0.38  * w + dx3, 0.62 * h + dy3),
      ),
      Paint()..color = const Color(0xFF60AAFF).withOpacity(0.18),
    );

    // ── 5. Triángulo mediano superior-derecha (rosa, muy sutil)
    final dx4 = _dx(0.05, math.pi * 1.5, 0.035, w);
    final dy4 = _dy(0.05, math.pi * 1.5, 0.03,  h);
    canvas.drawPath(
      _tri(
        Offset(0.62  * w + dx4, -0.12 * h + dy4),
        Offset(1.08  * w + dx4,  0.08 * h + dy4),
        Offset(0.75  * w + dx4,  0.50 * h + dy4),
      ),
      Paint()..color = const Color(0xFFEE88FF).withOpacity(0.20),
    );
  }

  @override
  bool shouldRepaint(_GeometricBgPainter old) => old.t != t;
}
