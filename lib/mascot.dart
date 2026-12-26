import 'package:flutter/material.dart';

import 'splash.dart';

/// Kaskali "U": paydo bo'lganda va bosilganda ko'z qisadi.
class Mascot extends StatefulWidget {
  const Mascot({super.key, this.width = 84});

  final double width;

  @override
  State<Mascot> createState() => _MascotState();
}

class _MascotState extends State<Mascot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _controller.forward(from: 0),
      child: SizedBox(
        width: widget.width,
        height: widget.width * 210 / 150,
        child: FittedBox(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (_, __) => CustomPaint(
              size: const Size(150, 210),
              painter: LogoPainter(_controller.value, word: false),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bolalari navbat bilan pastdan suzib chiqadi.
class Appear extends StatelessWidget {
  const Appear({super.key, required this.order, required this.child});

  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final total = 350 + order * 60;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(order * 60 / total, 1, curve: Curves.easeOutBack),
      child: child,
      builder: (_, value, child) => Opacity(
        opacity: value.clamp(0.0, 1.0),
        child: Transform.translate(
            offset: Offset(0, 24 * (1 - value)), child: child),
      ),
    );
  }
}
