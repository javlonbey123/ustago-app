import 'dart:math';

import 'package:flutter/material.dart';

import 'main.dart';

/// Orqa fonda suzib yuradigan asbob belgilari.
class FloatingBackground extends StatefulWidget {
  const FloatingBackground({super.key, required this.child});

  final Widget child;

  @override
  State<FloatingBackground> createState() => _FloatingBackgroundState();
}

class _FloatingBackgroundState extends State<FloatingBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  static const _items = [
    (Icons.bolt, 0.08, 0.08, 56.0),
    (Icons.water_drop, 0.78, 0.12, 44.0),
    (Icons.format_paint, 0.04, 0.82, 48.0),
    (Icons.build, 0.80, 0.86, 60.0),
    (Icons.ac_unit, 0.46, 0.03, 36.0),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Telefonda animatsiyalar o'chirilgan bo'lsa, harakatlanmaydi.
    if (MediaQuery.of(context).disableAnimations) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Stack(
      children: [
        for (var i = 0; i < _items.length; i++)
          Positioned(
            left: size.width * _items[i].$2,
            top: size.height * _items[i].$3,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (_, child) {
                final a = _controller.value * 2 * pi + i * 1.3;
                return Transform.translate(
                  offset: Offset(10 * cos(a), 16 * sin(a)),
                  child: Transform.rotate(angle: 0.2 * sin(a), child: child),
                );
              },
              child: Icon(_items[i].$1,
                  size: _items[i].$4, color: yellow.withValues(alpha: 0.35)),
            ),
          ),
        widget.child,
      ],
    );
  }
}
