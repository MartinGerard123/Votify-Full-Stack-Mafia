import 'dart:math' as math;
import 'package:flutter/material.dart';

class VotifyLoader extends StatefulWidget {
  final double dotSize;
  const VotifyLoader({Key? key, this.dotSize = 10}) : super(key: key);

  @override
  State<VotifyLoader> createState() => _VotifyLoaderState();
}

class _VotifyLoaderState extends State<VotifyLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const colors = [Color(0xFF6366F1), Color(0xFFEC4899), Color(0xFF2DD4BF)];
    final s = widget.dotSize;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (i) {
          final t = (_ctrl.value + i / 3.0) % 1.0;
          final scale = 0.4 + 0.6 * math.sin(t * math.pi);
          return Container(
            margin: EdgeInsets.symmetric(horizontal: s * 0.35),
            child: Transform.scale(
              scale: scale,
              child: Container(
                width: s,
                height: s,
                decoration: BoxDecoration(
                  color: colors[i],
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: colors[i].withOpacity(0.5 * scale),
                      blurRadius: s,
                      spreadRadius: 0,
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
