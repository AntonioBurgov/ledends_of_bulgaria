import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/epoch.dart';

// ─── MapPainter ───────────────────────────────────────────────────────────────
class MapPainter extends CustomPainter {
  final List<Epoch> epochs;
  final List<Offset> nodePositions;
  final Offset heroPosition;
  final String heroEmoji;

  MapPainter({
    required this.epochs,
    required this.nodePositions,
    required this.heroPosition,
    required this.heroEmoji,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawPath(canvas, size);
    _drawHero(canvas, size);
  }

  // ── Пътека между нивата ───────────────────────────────────────────────────
  void _drawPath(Canvas canvas, Size size) {
    if (nodePositions.length < 2) return;

    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.4)
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final pathPaint = Paint()
      ..color = const Color(0xFFFFD700).withValues(alpha: 0.85)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final shinePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < nodePositions.length - 1; i++) {
      final start = _toPixel(nodePositions[i], size);
      final end = _toPixel(nodePositions[i + 1], size);
      _drawDashedLine(canvas, start, end, shadowPaint);
      _drawDashedLine(canvas, start, end, pathPaint);
      _drawDashedLine(canvas, start, end, shinePaint);
    }
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    const dashLength = 10.0;
    const gapLength = 7.0;
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final length = math.sqrt(dx * dx + dy * dy);
    final unitX = dx / length;
    final unitY = dy / length;
    double drawn = 0;
    bool drawing = true;
    while (drawn < length) {
      final segLen = drawing ? dashLength : gapLength;
      final segEnd = math.min(drawn + segLen, length);
      if (drawing) {
        canvas.drawLine(
          Offset(start.dx + unitX * drawn, start.dy + unitY * drawn),
          Offset(start.dx + unitX * segEnd, start.dy + unitY * segEnd),
          paint,
        );
      }
      drawn += segLen;
      drawing = !drawing;
    }
  }

  // ── Герой ─────────────────────────────────────────────────────────────────
  void _drawHero(Canvas canvas, Size size) {
    final pos = _toPixel(heroPosition, size);

    // Glow
    canvas.drawCircle(
      pos,
      24,
      Paint()
        ..color = const Color(0xFFFFD700).withValues(alpha: 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );

    // Shadow
    canvas.drawCircle(
      pos + const Offset(0, 4),
      20,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // Body
    canvas.drawCircle(pos, 20, Paint()..color = const Color(0xFFFFD700));
    canvas.drawCircle(
      pos,
      20,
      Paint()
        ..color = Colors.white
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke,
    );

    // Emoji
    final tp = TextPainter(
      text: TextSpan(text: heroEmoji, style: const TextStyle(fontSize: 18)),
      textDirection: TextDirection.ltr,
    );
    tp.layout();
    tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
  }

  Offset _toPixel(Offset normalized, Size size) =>
      Offset(normalized.dx * size.width, normalized.dy * size.height);

  @override
  bool shouldRepaint(MapPainter old) =>
      old.heroPosition != heroPosition || old.epochs != epochs;
}
