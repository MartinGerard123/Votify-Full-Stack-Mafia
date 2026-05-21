import 'dart:math' as math;
import 'package:flutter/material.dart';

class AppSidebar extends StatefulWidget {
  final String activePage;
  final bool isDark;
  final VoidCallback? onDashboard;
  final VoidCallback? onRankings;
  final VoidCallback? onLogout;

  const AppSidebar({
    super.key,
    required this.activePage,
    this.isDark = false,
    this.onDashboard,
    this.onRankings,
    this.onLogout,
  });

  @override
  State<AppSidebar> createState() => _AppSidebarState();
}

class _AppSidebarState extends State<AppSidebar> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 15))..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Color get _bg => widget.isDark ? const Color(0xFF0D0D0D) : Colors.white.withOpacity(0.6);
  Color get _border => widget.isDark ? const Color(0xFF1F1F1F) : Colors.white;
  Color get _activeItem => widget.isDark ? const Color(0xFF1A1A1A) : Colors.white;
  Color get _activeBorder => widget.isDark ? const Color(0xFF333333) : Colors.transparent;
  Color get _activeIcon => widget.isDark ? Colors.white : const Color(0xFF111827);
  Color get _inactiveIcon => widget.isDark ? const Color(0xFF444444) : const Color(0xFF9CA3AF);

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      width: 96,
      margin: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _border, width: 1.5),
        boxShadow: widget.isDark
            ? [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 30, offset: const Offset(0, 10))]
            : [BoxShadow(color: const Color(0xFF2DD4BF).withOpacity(0.05), blurRadius: 30, offset: const Offset(0, 10))],
      ),
      child: Column(
        children: [
          const SizedBox(height: 28),
          _buildLogo(),
          const SizedBox(height: 40),
          _buildItem(Icons.dashboard_rounded, 'home', tooltip: 'Dashboard', onTap: widget.onDashboard),
          _buildItem(Icons.leaderboard_rounded, 'rankings', tooltip: 'Rankings', onTap: widget.onRankings),
          const Spacer(),
          _buildItem(Icons.logout_rounded, 'logout', tooltip: 'Cerrar Sesión', iconColor: const Color(0xFFEF4444), onTap: widget.onLogout),
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final angle = _ctrl.value * 2 * math.pi;
        final colors = widget.isDark
            ? const [Color(0xFFFBBF24), Color(0xFFF97316)]
            : const [Color(0xFF2DD4BF), Color(0xFFEC4899)];
        final glowColor = widget.isDark ? const Color(0xFFF97316) : const Color(0xFFEC4899);

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: colors,
              begin: Alignment(math.cos(angle), math.sin(angle)),
              end: Alignment(math.cos(angle + math.pi), math.sin(angle + math.pi)),
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: glowColor.withOpacity(0.45), blurRadius: 16, offset: const Offset(0, 4))],
          ),
          child: const Icon(Icons.how_to_vote_rounded, color: Colors.white, size: 24),
        );
      },
    );
  }

  Widget _buildItem(IconData icon, String page, {required String tooltip, Color? iconColor, VoidCallback? onTap}) {
    final isActive = widget.activePage == page;
    return Tooltip(
      message: tooltip,
      preferBelow: false,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isActive ? _activeItem : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: isActive ? Border.all(color: _activeBorder, width: 1) : null,
            boxShadow: isActive && !widget.isDark
                ? [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 15, offset: const Offset(0, 4))]
                : null,
          ),
          child: Icon(icon, color: isActive ? _activeIcon : (iconColor ?? _inactiveIcon), size: 24),
        ),
      ),
    );
  }
}
