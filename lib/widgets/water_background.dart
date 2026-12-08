import 'package:flutter/material.dart';

/// White-to-pale-blue gradient with strong, layered deep-blue waves at the
/// bottom, colored to match the AquaCare+ logo.
class WaterBackground extends StatelessWidget {
  final Widget child;

  const WaterBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xFFF2F8FF), Color(0xFFD6E8FB)],
          stops: [0.0, 0.5, 1.0],
        ),
      ),
      child: CustomPaint(
        painter: _WavePainter(),
        child: child,
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Drawn from back to front: logo blue, royal blue, deep navy blue
    _drawWave(canvas, size, 230, 45, const Color(0xFF2E7CF6), 0.55);
    _drawWave(canvas, size, 170, -50, const Color(0xFF1F4FD8), 0.80);
    _drawWave(canvas, size, 105, 40, const Color(0xFF0F2A7A), 0.95);
  }

  // waveHeight: distance from the bottom of the screen
  // curve: size of the wave (a negative number flips its direction)
  // alpha: strength of the colour (0.0 to 1.0)
  void _drawWave(Canvas canvas, Size size, double waveHeight, double curve,
      Color color, double alpha) {
    final w = size.width;
    final h = size.height;
    final y = h - waveHeight;

    final path = Path()
      ..moveTo(0, h)
      ..lineTo(0, y)
      ..quadraticBezierTo(w * 0.25, y - curve, w * 0.5, y)
      ..quadraticBezierTo(w * 0.75, y + curve, w, y)
      ..lineTo(w, h)
      ..close();

    canvas.drawPath(path, Paint()..color = color.withValues(alpha: alpha));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}