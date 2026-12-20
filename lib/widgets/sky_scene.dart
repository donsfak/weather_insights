import 'package:flutter/material.dart';

class SkyScene extends StatelessWidget {
  final Widget child;
  const SkyScene({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    final night = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: CustomPaint(painter: _Landscape(night), child: child),
    );
  }
}

class _Landscape extends CustomPainter {
  final bool night;
  _Landscape(this.night);
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final brush = Paint();
    final bounds = Offset.zero & size;
    brush.shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: night
          ? const [Color(0xff101d39), Color(0xff41487e)]
          : const [Color(0xff123955), Color(0xff147786), Color(0xff87cec4)],
      stops: night ? null : const [0, .72, 1],
    ).createShader(bounds);
    canvas.drawRect(bounds, brush);
    brush.shader = null;
    final orb = Offset(w * .84, h * .29);
    final radius = (w * .084).clamp(24.0, 70.0);
    for (final scale in [1.65, 1.3, 1.0]) {
      canvas.drawCircle(
        orb,
        radius * scale,
        brush
          ..color = scale > 1
              ? Colors.white.withValues(alpha: .08)
              : night
              ? const Color(0xffe0eaff)
              : const Color(0xffffd17b),
      );
    }
    if (night) {
      for (int i = 1; i < 36; i++) {
        canvas.drawCircle(
          Offset((i * 137) % w, (i * 53) % (h * .65)),
          1,
          brush..color = Colors.white54,
        );
      }
    }
    void ridge(Color color, List<double> heights) {
      final path = Path()..moveTo(0, h);
      for (final (index, y) in heights.indexed) {
        path.lineTo(w * index / (heights.length - 1), h * y);
      }
      canvas.drawPath(
        path
          ..lineTo(w, h)
          ..close(),
        brush..color = color,
      );
    }

    ridge(night ? const Color(0xff363869) : const Color(0xff4c999a), [
      .84,
      .78,
      .85,
      .74,
      .79,
      .61,
      .72,
      .53,
      .66,
    ]);
    ridge(night ? const Color(0xff242d55) : const Color(0xff236978), [
      .88,
      .86,
      .9,
      .82,
      .88,
      .74,
      .81,
      .69,
      .61,
    ]);
    ridge(night ? const Color(0xff172341) : const Color(0xff154658), [
      .88,
      .94,
      .92,
      .96,
      .87,
      .91,
      .84,
      .85,
      .76,
    ]);
  }

  @override
  bool shouldRepaint(_Landscape oldDelegate) => oldDelegate.night != night;
}
