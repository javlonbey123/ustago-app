import 'package:flutter/material.dart';

import 'main.dart';
import 'profile.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  @override
  void initState() {
    super.initState();
    _controller.forward().then((_) {
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(
          profile.value == null ? '/register' : '/home');
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: yellow,
      body: Center(
        child: FittedBox(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (_, __) => CustomPaint(
              size: const Size(300, 260),
              painter: LogoPainter(_controller.value),
            ),
          ),
        ),
      ),
    );
  }
}

/// "U" ustiga kaska tushadi, keyin "U" ko'zini qisadi.
class LogoPainter extends CustomPainter {
  LogoPainter(this.t, {this.word = true});

  final double t;
  final bool word;

  double _part(double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    final black = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 32;

    final u = Path()
      ..moveTo(36, 112)
      ..lineTo(36, 170)
      ..arcToPoint(const Offset(114, 170),
          radius: const Radius.circular(39), clockwise: false)
      ..lineTo(114, 112);
    canvas.drawPath(u, black);

    final label = TextPainter(
      text: const TextSpan(
        text: 'staGo',
        style: TextStyle(
            fontSize: 52, fontWeight: FontWeight.w800, color: ink),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    if (word) label.paint(canvas, Offset(136, 225 - label.height));

    if (t > 0.5) {
      final winking = t > 0.7 && t < 0.85;
      _eye(canvas, const Offset(62, 150));
      if (winking) {
        final lid = Path()
          ..moveTo(78, 152)
          ..quadraticBezierTo(88, 142, 98, 152);
        canvas.drawPath(lid, black..strokeWidth = 4);
      } else {
        _eye(canvas, const Offset(88, 150));
      }
      final smile = Path()
        ..moveTo(62, 174)
        ..quadraticBezierTo(75, 188, 89, 173);
      canvas.drawPath(smile, black..strokeWidth = 4);
    }

    final drop = Curves.bounceOut.transform(_part(0.05, 0.45));
    canvas.save();
    canvas.translate(0, -500 * (1 - drop));
    _hat(canvas);
    canvas.restore();
  }

  void _eye(Canvas canvas, Offset center) {
    canvas.drawCircle(center, 11, Paint()..color = Colors.white);
    canvas.drawCircle(center + const Offset(1, 1), 5.5, Paint()..color = ink);
  }

  void _hat(Canvas canvas) {
    const bounds = Rect.fromLTWH(20, 40, 110, 66);
    final shell = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.5),
        radius: 1,
        colors: [Color(0xFFFFC27A), Color(0xFFFF7A00), Color(0xFFA83E00)],
      ).createShader(bounds);
    final dome = Path()
      ..moveTo(23, 100)
      ..cubicTo(23, 28, 127, 28, 127, 100)
      ..close();
    canvas.drawShadow(dome, Colors.black, 5, false);
    canvas.drawPath(dome, shell);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(9, 92, 136, 15), const Radius.circular(8)),
      shell,
    );
  }

  @override
  bool shouldRepaint(LogoPainter old) => old.t != t;
}
