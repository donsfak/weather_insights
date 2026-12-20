import 'package:flutter/material.dart';

class SkyScene extends StatelessWidget {
  final Widget child;
  final String? weatherCode;
  final int? localHour;
  const SkyScene({
    super.key,
    required this.child,
    this.weatherCode,
    this.localHour,
  });

  @override
  Widget build(BuildContext context) {
    final night =
        weatherCode?.endsWith('n') ??
        Theme.of(context).brightness == Brightness.dark;
    final twilight =
        localHour != null && const {5, 6, 7, 17, 18, 19}.contains(localHour);
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: CustomPaint(
        painter: _Landscape(
          night,
          twilight,
          weatherCode?.replaceAll(RegExp('[dn]'), '') ?? '01',
        ),
        child: child,
      ),
    );
  }
}

class _Landscape extends CustomPainter {
  final bool night, twilight;
  final String code;
  const _Landscape(this.night, this.twilight, this.code);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final brush = Paint();
    final bounds = Offset.zero & size;
    final rain = const {'09', '10', '11'}.contains(code);
    final snow = code == '13';
    final muted = rain || snow || code == '04' || code == '50';
    final colors = switch ((night, muted, twilight)) {
      (true, true, _) => const [Color(0xff0b1528), Color(0xff394862)],
      (false, true, _) => const [Color(0xff23394d), Color(0xff7098a4)],
      (_, _, true) => const [
        Color(0xff35295b),
        Color(0xffb55864),
        Color(0xffffba76),
      ],
      (true, _, _) => const [
        Color(0xff0a1630),
        Color(0xff374a80),
        Color(0xff607ab0),
      ],
      _ => const [Color(0xff07496b), Color(0xff16869b), Color(0xff8bded1)],
    };
    brush.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: colors,
    ).createShader(bounds);
    canvas.drawRect(bounds, brush);
    brush.shader = null;
    if (night && !muted) {
      for (var i = 1; i < 45; i++) {
        canvas.drawCircle(
          Offset((i * 137) % w, (i * 53) % (h * .65)),
          i % 4 == 0 ? 1.4 : .8,
          brush..color = Colors.white60,
        );
      }
    }
    final center = Offset(w * .82, h * .40);
    final r = (w * .09).clamp(23.0, 46.0);
    if (!muted || snow) {
      final light = night ? const Color(0xffeaf6ff) : const Color(0xffffdf92);
      brush.shader = RadialGradient(
        colors: [light.withValues(alpha: .45), light.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: center, radius: r * 2.4));
      canvas.drawCircle(center, r * 2.4, brush);
      brush.shader = null;
      final disk = Path()..addOval(Rect.fromCircle(center: center, radius: r));
      final cutout = Path()
        ..addOval(
          Rect.fromCircle(
            center: center + Offset(.42 * r, -.28 * r),
            radius: .9 * r,
          ),
        );
      canvas.drawPath(
        night ? Path.combine(PathOperation.difference, disk, cutout) : disk,
        brush..color = light,
      );
    }

    void cloud(double x, double y, double scale, double opacity) {
      final path = Path()
        ..moveTo(x - 1.9 * scale, y)
        ..cubicTo(
          x - 2 * scale,
          y - .53 * scale,
          x - 1.5 * scale,
          y - .74 * scale,
          x - scale,
          y - .64 * scale,
        )
        ..cubicTo(
          x - .72 * scale,
          y - 1.8 * scale,
          x + .84 * scale,
          y - 1.4 * scale,
          x + .84 * scale,
          y - .56 * scale,
        )
        ..quadraticBezierTo(
          x + 1.75 * scale,
          y - .65 * scale,
          x + 1.86 * scale,
          y,
        )
        ..close();
      canvas.drawPath(
        path,
        brush..color = Colors.white.withValues(alpha: opacity),
      );
    }

    if (code != '01') {
      cloud(w * .93, h * .49, r * 1.26, .54);
      cloud(w * .64, h * .53, r * .74, .29);
      if (muted) cloud(w * .83, h * .39, r * 1.74, .24);
    }
    if (rain || snow) {
      for (int i = 0; i < 46; i++) {
        final p = Offset(
          w * .58 + (i * 37) % (w * .45),
          h * .51 + (i * 23) % (h * .31),
        );
        brush
          ..color = Colors.white60
          ..strokeWidth = 1.6;
        if (snow) {
          canvas.drawCircle(p, i % 2 == 0 ? 1.6 : 2.3, brush);
        } else {
          canvas.drawLine(p, p + const Offset(-3, 9), brush);
        }
      }
    }
    if (code == '11') {
      canvas.drawPath(
        Path()
          ..moveTo(w * .85, h * .46)
          ..relativeLineTo(-22, 32)
          ..relativeLineTo(12, 0)
          ..relativeLineTo(-9, 26)
          ..relativeLineTo(31, -37)
          ..relativeLineTo(-14, 0)
          ..close(),
        brush..color = const Color(0xffffedac),
      );
    }
    if (code == '50') {
      for (int i = 0; i < 4; i++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * (.54 + i * .06), h * .55 + i * 14, w * .38, 5),
            const Radius.circular(4),
          ),
          brush..color = Colors.white38,
        );
      }
    }
    void ridge(Color color, List<double> heights) {
      final path = Path()..moveTo(0, h);
      for (final (i, y) in heights.indexed) {
        path.lineTo(w * i / (heights.length - 1), h * y);
      }
      canvas.drawPath(
        path
          ..lineTo(w, h)
          ..close(),
        brush..color = color,
      );
    }

    ridge(
      snow
          ? const Color(0xffd9ebf4)
          : night
          ? const Color(0xff33436b)
          : twilight
          ? const Color(0xff964f69)
          : const Color(0xff428d99),
      [.87, .78, .82, .72, .8, .66, .72, .57, .67],
    );
    ridge(night ? const Color(0xff202d50) : const Color(0xff225566), [
      .87,
      .85,
      .91,
      .8,
      .87,
      .75,
      .81,
      .7,
      .64,
    ]);
    ridge(night ? const Color(0xff111f38) : const Color(0xff103447), [
      .9,
      .94,
      .92,
      .96,
      .87,
      .91,
      .84,
      .85,
      .76,
    ]);

    // Reserve a dark reading area even with a bright sky or enlarged type.
    brush.shader = const LinearGradient(
      colors: [Color(0xb3082336), Color(0x85082336), Color(0x00082336)],
      stops: [0, .5, .83],
    ).createShader(bounds);
    canvas.drawRect(bounds, brush);
    brush.shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0x6608182c),
        Colors.transparent,
        Colors.transparent,
        Color(0x7308182c),
      ],
      stops: [0, .3, .46, .72],
    ).createShader(bounds);
    canvas.drawRect(bounds, brush);
  }

  @override
  bool shouldRepaint(_Landscape old) =>
      old.night != night || old.code != code || old.twilight != twilight;
}
