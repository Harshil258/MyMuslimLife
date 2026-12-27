import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'tokens.dart';

class BearingDial extends CustomPainter {
  const BearingDial(this.angle);
  final double angle;
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(r / 140);
    const brass = dialBrass;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final v in [68.0, 101.0, 134.0, 139.0]) {
      canvas.drawCircle(
        Offset.zero,
        v,
        p
          ..color = dialRing
          ..strokeWidth = .8,
      );
    }
    for (int i = 0; i < 120; i++) {
      canvas.drawLine(
        const Offset(0, -128),
        Offset(0, i % 5 == 0 ? -116 : -123),
        p
          ..strokeWidth = (i % 5 == 0 ? 2 : 1)
          ..color = (i % 5 == 0 ? brass : dialTick),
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
            color: i == 0 ? brass : cream,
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
        p..color = i == 0 ? brass : primaryOnDark,
      );
      canvas.drawPath(
        Path()
          ..moveTo(0, -76)
          ..lineTo(0, 0)
          ..lineTo(-14, 0)
          ..close(),
        p..color = needleShade,
      );
      canvas.rotate(math.pi);
    }
    canvas.drawCircle(Offset.zero, 12, p..color = midnight);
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
    const gold = focusGold;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(
      Offset.zero,
      123,
      p
        ..color = focusTrack
        ..strokeWidth = 9,
    );
    canvas.drawCircle(
      Offset.zero,
      99,
      p
        ..color = focusRing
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
          ..color = i % 5 == 0 ? gold : focusTick,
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
    canvas.drawCircle(const Offset(0, -123), 4, p..color = indigoShade);
  }

  @override
  bool shouldRepaint(FocusDial old) => old.progress != progress;
}
