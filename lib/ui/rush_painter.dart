import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:color_rush/game/color_rush_game.dart';

class RushPainter extends CustomPainter {
  final ColorRushGame game;
  final double screenWidth;
  final double screenHeight;

  RushPainter({
    required this.game,
    required this.screenWidth,
    required this.screenHeight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawBackground(canvas, size);
    _drawParallaxDots(canvas, size);

    // Apply shake offset
    final shakeOffset = _getShakeOffset();
    canvas.save();
    canvas.translate(shakeOffset.dx, shakeOffset.dy);

    _drawTrack(canvas, size);
    _drawBall(canvas, size);
    _drawParticles(canvas);

    canvas.restore();

    _drawColorIndicators(canvas, size);
    _drawScore(canvas, size);
  }

  Offset _getShakeOffset() {
    if (game.shakeAmount <= 0) return Offset.zero;
    final rng = Random();
    return Offset(
      (rng.nextDouble() - 0.5) * 2 * game.shakeAmount,
      (rng.nextDouble() - 0.5) * 2 * game.shakeAmount,
    );
  }

  void _drawBackground(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(0, size.height),
        [
          const Color(0xFF0D0D2B),
          const Color(0xFF1A1A3E),
          const Color(0xFF0D0D2B),
        ],
        [0.0, 0.5, 1.0],
      );
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);
  }

  void _drawParallaxDots(Canvas canvas, Size size) {
    final paint = Paint();
    for (final dot in game.parallaxDots) {
      paint.color = Colors.white.withValues(alpha: dot.opacity);
      canvas.drawCircle(Offset(dot.x, dot.y), dot.size, paint);
    }
  }

  void _drawTrack(Canvas canvas, Size size) {
    final trackY = size.height / 2;
    final trackTop = trackY - ColorRushGame.trackHeight / 2;
    final trackPaint = Paint();

    // Draw track border/shadow
    final borderPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    for (final seg in game.segments) {
      if (seg.endX < 0 || seg.startX > size.width) continue;

      final rect = Rect.fromLTWH(
        seg.startX,
        trackTop,
        seg.width,
        ColorRushGame.trackHeight,
      );

      // Segment fill
      trackPaint.color = seg.color.withValues(alpha: 0.85);
      canvas.drawRect(rect, trackPaint);

      // Subtle inner gradient overlay
      final gradPaint = Paint()
        ..shader = ui.Gradient.linear(
          Offset(seg.startX, trackTop),
          Offset(seg.startX, trackTop + ColorRushGame.trackHeight),
          [
            Colors.white.withValues(alpha: 0.15),
            Colors.transparent,
            Colors.black.withValues(alpha: 0.15),
          ],
          [0.0, 0.5, 1.0],
        );
      canvas.drawRect(rect, gradPaint);

      // Border
      canvas.drawRect(rect, borderPaint);

      // Segment divider line — thicker and brighter so transitions are obvious
      final dividerPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.6)
        ..strokeWidth = 3;
      canvas.drawLine(
        Offset(seg.startX, trackTop - 8),
        Offset(seg.startX, trackTop + ColorRushGame.trackHeight + 8),
        dividerPaint,
      );
    }

    // Draw upcoming color labels above the track for each visible segment ahead of ball
    final ballX = size.width * ColorRushGame.ballScreenRatio;
    final labelPaint = Paint();
    for (final seg in game.segments) {
      // Only label segments that are ahead of the ball and on screen
      if (seg.startX > ballX && seg.startX < size.width) {
        // Draw a small color circle preview above the track at the segment start
        final previewX = seg.startX + 20;
        final previewY = trackTop - 22;
        labelPaint.color = seg.color;
        canvas.drawCircle(Offset(previewX, previewY), 8, labelPaint);
        // White border
        canvas.drawCircle(
          Offset(previewX, previewY),
          8,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.5)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
    }
  }

  void _drawBall(Canvas canvas, Size size) {
    final ballX = size.width * ColorRushGame.ballScreenRatio;
    final trackY = size.height / 2;
    final ballY = trackY - ColorRushGame.trackHeight / 2 + ColorRushGame.ballRadius;
    final center = Offset(ballX, ballY);
    final color = game.ballColor;

    // Glow effect
    for (int i = 3; i >= 0; i--) {
      final glowRadius = ColorRushGame.ballRadius + i * 6.0;
      final glowPaint = Paint()
        ..color = color.withValues(alpha: 0.1 - i * 0.02)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawCircle(center, glowRadius, glowPaint);
    }

    // Ball body with gradient
    final ballPaint = Paint()
      ..shader = ui.Gradient.radial(
        Offset(ballX - 5, ballY - 5),
        ColorRushGame.ballRadius,
        [
          Color.lerp(color, Colors.white, 0.4)!,
          color,
          Color.lerp(color, Colors.black, 0.3)!,
        ],
        [0.0, 0.5, 1.0],
      );
    canvas.drawCircle(center, ColorRushGame.ballRadius, ballPaint);

    // Highlight
    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.5);
    canvas.drawCircle(
      Offset(ballX - 5, ballY - 5),
      ColorRushGame.ballRadius * 0.3,
      highlightPaint,
    );

    // Border
    final borderPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, ColorRushGame.ballRadius, borderPaint);
  }

  void _drawParticles(Canvas canvas) {
    for (final p in game.particles) {
      final paint = Paint()
        ..color = p.color.withValues(alpha: p.opacity);
      canvas.drawCircle(Offset(p.x, p.y), p.size * p.opacity, paint);
    }
  }

  void _drawColorIndicators(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    const indicatorSize = 24.0;
    const spacing = 16.0;
    final numColors = game.started
        ? (game.score < 10 ? 2 : 3)
        : 2;

    final totalWidth =
        numColors * indicatorSize + (numColors - 1) * spacing;
    final startX = centerX - totalWidth / 2;

    for (int i = 0; i < numColors; i++) {
      final x = startX + i * (indicatorSize + spacing) + indicatorSize / 2;
      const y = 50.0;
      final color = ColorRushGame.gameColors[i];
      final isSelected = i == game.ballColorIndex;

      // Selection ring
      if (isSelected) {
        final ringPaint = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3;
        canvas.drawCircle(Offset(x, y), indicatorSize / 2 + 4, ringPaint);

        // Glow
        final glowPaint = Paint()
          ..color = color.withValues(alpha: 0.4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
        canvas.drawCircle(Offset(x, y), indicatorSize / 2 + 6, glowPaint);
      }

      // Color circle
      final circlePaint = Paint()..color = color;
      canvas.drawCircle(Offset(x, y), indicatorSize / 2, circlePaint);

      // Border
      final borderPaint = Paint()
        ..color = Colors.white.withValues(alpha: isSelected ? 0.8 : 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      canvas.drawCircle(Offset(x, y), indicatorSize / 2, borderPaint);
    }
  }

  void _drawScore(Canvas canvas, Size size) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: '${game.score}',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 32,
          fontWeight: FontWeight.bold,
          shadows: [
            Shadow(
              color: Colors.black54,
              blurRadius: 4,
              offset: Offset(2, 2),
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(size.width - textPainter.width - 24, 36),
    );

    // Stage label
    final labelPainter = TextPainter(
      text: TextSpan(
        text: 'STAGE',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.6),
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 2,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    labelPainter.layout();
    labelPainter.paint(
      canvas,
      Offset(size.width - labelPainter.width - 24, 22),
    );
  }

  @override
  bool shouldRepaint(covariant RushPainter oldDelegate) => true;
}
