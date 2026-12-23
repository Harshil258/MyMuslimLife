import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// An original, decorative landscape. No part of it encodes prayer or lunar data.
class Horizon extends CustomPainter {
  const Horizon(this.mirror);
  final bool mirror;
  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    if (mirror) {
      c.translate(w, 0);
      c.scale(-1, 1);
    }
    final rect = Offset.zero & size;
    final p = Paint();
    c.drawRect(
      rect,
      p
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff0b241c), Color(0xff14532d), Color(0xff2d6a4f)],
        ).createShader(rect),
    );
    final sun = Offset(w * .81, h - 101);
    c.drawCircle(
      sun,
      150,
      p
        ..shader = const RadialGradient(
          colors: [Color(0x88ffe6a2), Color(0x00e9c46a)],
        ).createShader(Rect.fromCircle(center: sun, radius: 150)),
    );
    p.shader = null;
    for (final r in [39.0, 56.0, 76.0, 101.0, 131.0]) {
      c.drawCircle(
        sun,
        r,
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = .8
          ..color = const Color(0x38ffedc4),
      );
    }
    p.style = PaintingStyle.fill;
    final rng = math.Random(12);
    for (int i = 0; i < 32; i++) {
      final x = w * (.45 + .54 * rng.nextDouble()),
          y = (h - 100) * rng.nextDouble();
      final r = i % 7 == 0 ? 2.8 : .8;
      p.color = const Color(0x96ffefcb);
      c.drawPath(
        Path()
          ..moveTo(x - r, y)
          ..lineTo(x - .4, y - .4)
          ..lineTo(x, y - r * 1.4)
          ..lineTo(x + .4, y - .4)
          ..lineTo(x + r, y)
          ..lineTo(x + .4, y + .4)
          ..lineTo(x, y + r * 1.4)
          ..lineTo(x - .4, y + .4)
          ..close(),
        p,
      );
    }
    c.drawCircle(sun, 24, p..color = const Color(0xffffdfa3));
    c.save();
    c.translate(0, h);
    c.scale(w / 360, 1);
    void fill(Path path, int color) =>
        c.drawPath(path, p..color = Color(color));
    fill(
      Path()
        ..moveTo(0, -52)
        ..quadraticBezierTo(100, -112, 180, -77)
        ..quadraticBezierTo(216, -57, 258, -83)
        ..quadraticBezierTo(313, -114, 360, -96)
        ..lineTo(360, 0)
        ..lineTo(0, 0)
        ..close(),
      0xff40916c,
    );
    fill(
      Path()
        ..moveTo(0, -59)
        ..quadraticBezierTo(110, -20, 231, -69)
        ..quadraticBezierTo(292, -94, 360, -58)
        ..lineTo(360, 0)
        ..lineTo(0, 0)
        ..close(),
      0xff2d6a4f,
    );
    fill(
      Path()
        ..moveTo(0, -38)
        ..quadraticBezierTo(85, -94, 212, -38)
        ..quadraticBezierTo(284, -12, 360, -78)
        ..lineTo(360, 0)
        ..lineTo(0, 0)
        ..close(),
      0xff1b4332,
    );
    void tree(double x, double y, double height, int color) {
      fill(
        Path()
          ..moveTo(x, y - height)
          ..cubicTo(x + 4, y - height * .82, x + 6, y - 4, x, y)
          ..cubicTo(x - 6, y - 4, x - 4, y - height * .82, x, y - height),
        color,
      );
    }

    for (int i = 0; i < 24; i++) {
      final x = 210 + i * 7.0;
      tree(x, -23 - (x - 210) * .13, 10 + rng.nextDouble() * 25, 0xff123129);
    }
    const ink = 0xff0b241c;
    for (final x in [252.0, 327.0]) {
      fill(
        Path()
          ..moveTo(x - 4, -27)
          ..lineTo(x - 2, -85)
          ..lineTo(x - 4, -89)
          ..lineTo(x - 2, -89)
          ..lineTo(x, -105)
          ..lineTo(x + 2, -89)
          ..lineTo(x + 4, -89)
          ..lineTo(x + 2, -85)
          ..lineTo(x + 4, -27)
          ..close(),
        ink,
      );
    }
    fill(
      Path()
        ..moveTo(260, -26)
        ..lineTo(260, -54)
        ..lineTo(268, -54)
        ..cubicTo(263, -73, 285, -74, 289, -92)
        ..cubicTo(293, -74, 315, -73, 310, -54)
        ..lineTo(319, -54)
        ..lineTo(319, -26)
        ..close(),
      ink,
    );
    for (int i = 0; i < 6; i++) {
      final x = 269.0 + i * 8;
      fill(
        Path()
          ..moveTo(x, -41)
          ..lineTo(x, -47)
          ..quadraticBezierTo(x + 1.5, -52, x + 3, -47)
          ..lineTo(x + 3, -41)
          ..close(),
        0xffe7bd77,
      );
    }
    fill(
      Path()
        ..moveTo(0, -28)
        ..quadraticBezierTo(86, -5, 205, -26)
        ..quadraticBezierTo(277, -37, 360, -38)
        ..lineTo(360, 0)
        ..lineTo(0, 0)
        ..close(),
      ink,
    );
    c.restore();
    c.drawRect(
      rect,
      p
        ..shader = const LinearGradient(
          colors: [Color(0xc90b241c), Color(0xa10b241c), Color(0x000b241c)],
          stops: [0, .43, .8],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(Horizon old) => old.mirror != mirror;
}

class BearingDial extends CustomPainter {
  const BearingDial(this.angle);
  final double angle;
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(r / 140);
    const brass = Color(0xffffd998);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final v in [68.0, 101.0, 134.0, 139.0]) {
      canvas.drawCircle(
        Offset.zero,
        v,
        p
          ..color = const Color(0x50b7d6c2)
          ..strokeWidth = .8,
      );
    }
    for (int i = 0; i < 120; i++) {
      canvas.drawLine(
        const Offset(0, -128),
        Offset(0, i % 5 == 0 ? -116 : -123),
        p
          ..strokeWidth = (i % 5 == 0 ? 2 : 1)
          ..color = (i % 5 == 0 ? brass : const Color(0x88b7d6c2)),
      );
      canvas.rotate(math.pi / 60);
    }
    for (final (i, s) in ['N', 'E', 'S', 'W'].indexed) {
      final tp = TextPainter(
        text: TextSpan(
          text: s,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: i == 0 ? brass : Colors.white,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(
          86 * math.sin(i * math.pi / 2) - tp.width / 2,
          -86 * math.cos(i * math.pi / 2) - tp.height / 2,
        ),
      );
    }
    canvas.rotate(angle * math.pi / 180);
    p.style = PaintingStyle.fill;
    canvas.drawCircle(const Offset(0, -122), 5, p..color = brass);
    for (int i = 0; i < 2; i++) {
      canvas.drawPath(
        Path()
          ..moveTo(0, -76)
          ..lineTo(14, 0)
          ..lineTo(-14, 0)
          ..close(),
        p..color = i == 0 ? brass : const Color(0xff9cc5ae),
      );
      canvas.drawPath(
        Path()
          ..moveTo(0, -76)
          ..lineTo(0, 0)
          ..lineTo(-14, 0)
          ..close(),
        p..color = const Color(0x400b241c),
      );
      canvas.rotate(math.pi);
    }
    canvas.drawCircle(Offset.zero, 12, p..color = const Color(0xff0f3d2e));
    canvas.drawCircle(Offset.zero, 6, p..color = brass);
  }

  @override
  bool shouldRepaint(BearingDial old) => old.angle != angle;
}

class FocusDial extends CustomPainter {
  const FocusDial(this.progress);
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.shortestSide / 280);
    const gold = Color(0xffffdb9d);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(
      Offset.zero,
      123,
      p
        ..color = const Color(0x3740916c)
        ..strokeWidth = 9,
    );
    canvas.drawCircle(
      Offset.zero,
      99,
      p
        ..color = const Color(0x5574c69d)
        ..strokeWidth = 1,
    );
    final angle = progress.clamp(0.0, 1.0) * 2 * math.pi;
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: 123),
      -math.pi / 2,
      angle,
      false,
      p
        ..color = gold
        ..strokeWidth = 6,
    );
    for (int i = 0; i < 60; i++) {
      canvas.drawLine(
        Offset(0, i % 5 == 0 ? -104 : -108),
        const Offset(0, -112),
        p
          ..strokeWidth = i % 5 == 0 ? 2 : 1
          ..color = i % 5 == 0 ? gold : const Color(0x5fffffff),
      );
      canvas.rotate(math.pi / 30);
    }
    canvas.rotate(angle);
    canvas.drawCircle(
      const Offset(0, -123),
      10,
      p
        ..style = PaintingStyle.fill
        ..color = gold,
    );
    canvas.drawCircle(
      const Offset(0, -123),
      4,
      p..color = const Color(0xff1b4332),
    );
  }

  @override
  bool shouldRepaint(FocusDial old) => old.progress != progress;
}
