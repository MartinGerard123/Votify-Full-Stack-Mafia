import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

const _kPink     = Color(0xFFEC4899);
const _kIndigo   = Color(0xFF6366F1);
const _kTeal     = Color(0xFF2DD4BF);
const _kIndigoDk = Color(0xFF4F46E5);
const _kViolet   = Color(0xFF8B5CF6);

ThemeData _calendarTheme() => ThemeData.light().copyWith(
  colorScheme: const ColorScheme.light(
    primary: _kIndigo,
    onPrimary: Colors.white,
    surface: Colors.transparent,
    onSurface: Color(0xFF111827),
    onSurfaceVariant: Color(0xFF6B7280),
  ),
  textTheme: GoogleFonts.interTextTheme(ThemeData.light().textTheme),
  iconTheme: const IconThemeData(color: Color(0xFF6B7280)),
);

// ─── Dialog content ───────────────────────────────────────────────────────────

class _DateTimePickerDialog extends StatefulWidget {
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final String dateHelpText;
  final String timeHelpText;

  const _DateTimePickerDialog({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    required this.dateHelpText,
    required this.timeHelpText,
  });

  @override
  State<_DateTimePickerDialog> createState() => _DateTimePickerDialogState();
}

class _DateTimePickerDialogState extends State<_DateTimePickerDialog> {
  late DateTime _selectedDate;
  late int _hours;
  late int _minutes;
  int _page = 0;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
    _hours = widget.initialDate.hour;
    _minutes = widget.initialDate.minute;
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToTime() {
    _pageController.animateToPage(
      1,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
    setState(() => _page = 1);
  }

  void _goToDate() {
    _pageController.animateToPage(
      0,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
    setState(() => _page = 0);
  }

  void _confirm() {
    Navigator.pop(context, DateTime(
      _selectedDate.year, _selectedDate.month, _selectedDate.day,
      _hours, _minutes,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(color: Colors.black.withAlpha(25), blurRadius: 50, offset: const Offset(0, 24)),
              BoxShadow(color: _kIndigo.withAlpha(30), blurRadius: 20, offset: const Offset(0, 8)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 3,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [_kPink, _kIndigo, _kTeal]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(child: _StepDots(page: _page)),
                      const SizedBox(height: 16),
                      _buildHeader(),
                      const SizedBox(height: 16),
                      const Divider(color: Color(0xFFE8EBF5), height: 1),
                      SizedBox(
                        height: 310,
                        child: PageView(
                          controller: _pageController,
                          physics: const NeverScrollableScrollPhysics(),
                          children: [_buildDatePage(), _buildTimePage()],
                        ),
                      ),
                      const Divider(color: Color(0xFFE8EBF5), height: 1),
                      const SizedBox(height: 16),
                      _buildButtons(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final onDatePage = _page == 0;
    final label = onDatePage ? widget.dateHelpText : widget.timeHelpText;
    final display = onDatePage
        ? _formatDate(_selectedDate)
        : '${_hours.toString().padLeft(2, '0')}:${_minutes.toString().padLeft(2, '0')}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(
            label.toUpperCase(),
            key: ValueKey(onDatePage),
            style: GoogleFonts.inter(
              fontSize: 10, fontWeight: FontWeight.w700,
              color: const Color(0xFF9CA3AF), letterSpacing: 1.2,
            ),
          ),
        ),
        const SizedBox(height: 4),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.0, 0.12),
                end: Offset.zero,
              ).animate(anim),
              child: child,
            ),
          ),
          child: ShaderMask(
            key: ValueKey(onDatePage),
            shaderCallback: (b) => const LinearGradient(
              colors: [_kIndigoDk, _kViolet],
            ).createShader(b),
            child: Text(
              display,
              style: GoogleFonts.inter(
                fontSize: 22, fontWeight: FontWeight.w800,
                color: Colors.white, letterSpacing: -0.3,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDatePage() {
    return Theme(
      data: _calendarTheme(),
      child: CalendarDatePicker(
        initialDate: _selectedDate,
        firstDate: widget.firstDate,
        lastDate: widget.lastDate,
        onDateChanged: (d) => setState(() => _selectedDate = d),
      ),
    );
  }

  Widget _buildTimePage() {
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _TimeInput(
            value: _hours,
            max: 23,
            label: 'HH',
            onChanged: (v) => setState(() => _hours = v),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              ':',
              style: GoogleFonts.inter(
                fontSize: 44, fontWeight: FontWeight.w800,
                color: _kIndigo, height: 1,
              ),
            ),
          ),
          _TimeInput(
            value: _minutes,
            max: 59,
            label: 'MM',
            onChanged: (v) => setState(() => _minutes = v),
          ),
        ],
      ),
    );
  }

  Widget _buildButtons() {
    return Row(children: [
      Expanded(
        child: OutlinedButton(
          onPressed: _page == 0 ? () => Navigator.pop(context) : _goToDate,
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF6B7280),
            side: const BorderSide(color: Color(0xFFE5E7EB), width: 1.5),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: Text(
              _page == 0 ? 'Cancelar' : 'Atrás',
              key: ValueKey(_page),
              style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14),
            ),
          ),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_kIndigoDk, _kViolet]),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(color: _kIndigo.withAlpha(70), blurRadius: 12, offset: const Offset(0, 4)),
            ],
          ),
          child: ElevatedButton(
            onPressed: _page == 0 ? _goToTime : _confirm,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              padding: const EdgeInsets.symmetric(vertical: 14),
              elevation: 0,
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: Text(
                _page == 0 ? 'Siguiente →' : 'Confirmar',
                key: ValueKey(_page),
                style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ),
          ),
        ),
      ),
    ]);
  }

  String _formatDate(DateTime d) {
    const meses = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
      'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'];
    const dias = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];
    return '${_cap(dias[d.weekday - 1])}, ${d.day} de ${meses[d.month - 1]}';
  }

  String _cap(String s) => s[0].toUpperCase() + s.substring(1);
}

// ─── Step dots ────────────────────────────────────────────────────────────────

class _StepDots extends StatelessWidget {
  final int page;
  const _StepDots({required this.page});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(2, (i) {
        final active = i == page;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: active ? 20 : 6,
          height: 6,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            color: active ? _kIndigo : const Color(0xFFE5E7EB),
          ),
        );
      }),
    );
  }
}

// ─── Time input ───────────────────────────────────────────────────────────────

class _TimeInput extends StatefulWidget {
  final int value;
  final int max;
  final String label;
  final ValueChanged<int> onChanged;

  const _TimeInput({
    required this.value,
    required this.max,
    required this.label,
    required this.onChanged,
  });

  @override
  State<_TimeInput> createState() => _TimeInputState();
}

class _TimeInputState extends State<_TimeInput> {
  late TextEditingController _ctrl;
  late FocusNode _focus;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: _fmt(widget.value));
    _focus = FocusNode()..addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(_TimeInput old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value && !_focus.hasFocus) {
      _ctrl.text = _fmt(widget.value);
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChange);
    _focus.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  String _fmt(int v) => v.toString().padLeft(2, '0');

  void _onFocusChange() {
    setState(() {});
    if (!_focus.hasFocus) _commit();
  }

  void _commit() {
    final parsed = int.tryParse(_ctrl.text);
    final clamped = (parsed ?? widget.value).clamp(0, widget.max);
    widget.onChanged(clamped);
    _ctrl.text = _fmt(clamped);
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focus.hasFocus;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _TimeArrow(
          icon: Icons.keyboard_arrow_up_rounded,
          onTap: () => widget.onChanged((widget.value + 1) % (widget.max + 1)),
        ),
        const SizedBox(height: 8),
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 82,
          height: 78,
          decoration: BoxDecoration(
            color: focused ? const Color(0xFFEEF2FF) : const Color(0xFFF5F7FF),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: focused ? _kIndigo : const Color(0xFFD4D8F0),
              width: focused ? 2 : 1.5,
            ),
            boxShadow: focused
                ? [BoxShadow(color: _kIndigo.withAlpha(35), blurRadius: 10, offset: const Offset(0, 3))]
                : [],
          ),
          child: Center(
            child: TextField(
              controller: _ctrl,
              focusNode: _focus,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              maxLength: 2,
              cursorColor: _kIndigo,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: GoogleFonts.inter(
                fontSize: 34,
                fontWeight: FontWeight.w800,
                color: _kIndigoDk,
                height: 1,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                counterText: '',
                contentPadding: EdgeInsets.zero,
                isDense: true,
              ),
              onChanged: (text) {
                final parsed = int.tryParse(text);
                if (parsed != null && parsed >= 0 && parsed <= widget.max) {
                  widget.onChanged(parsed);
                }
              },
              onSubmitted: (_) => _commit(),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _TimeArrow(
          icon: Icons.keyboard_arrow_down_rounded,
          onTap: () => widget.onChanged((widget.value - 1 + widget.max + 1) % (widget.max + 1)),
        ),
        const SizedBox(height: 6),
        Text(
          widget.label,
          style: GoogleFonts.inter(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF9CA3AF),
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }
}

class _TimeArrow extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _TimeArrow({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 44,
        height: 32,
        decoration: BoxDecoration(
          color: _kIndigo.withAlpha(18),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Icon(icon, size: 26, color: _kIndigo.withAlpha(170)),
        ),
      ),
    );
  }
}

// ─── Public API ───────────────────────────────────────────────────────────────

/// Centered dialog with scale+fade entrance, slides from date to time.
/// Returns a [DateTime] with both date and time, or null if cancelled.
Future<DateTime?> mostrarSelectorFechaHora(
  BuildContext context, {
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  String dateHelpText = 'Selecciona una fecha',
  String timeHelpText = 'Selecciona la hora',
}) {
  return showGeneralDialog<DateTime>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'cerrar',
    barrierColor: Colors.black.withAlpha(55),
    transitionDuration: const Duration(milliseconds: 300),
    transitionBuilder: (ctx, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
      return ScaleTransition(
        scale: Tween<double>(begin: 0.88, end: 1.0).animate(curved),
        child: FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
          child: child,
        ),
      );
    },
    pageBuilder: (ctx, _, __) => _DateTimePickerDialog(
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      dateHelpText: dateHelpText,
      timeHelpText: timeHelpText,
    ),
  );
}
