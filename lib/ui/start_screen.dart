import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'package:color_rush/game/color_rush_game.dart';

class StartScreen extends StatefulWidget {
  final int highScore;
  final VoidCallback onStart;

  const StartScreen({
    super.key,
    required this.highScore,
    required this.onStart,
  });

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen>
    with SingleTickerProviderStateMixin {
  late Ticker _ticker;
  double _time = 0;
  final List<_FloatingDot> _dots = [];

  @override
  void initState() {
    super.initState();
    final rng = Random(99);
    for (int i = 0; i < 40; i++) {
      _dots.add(_FloatingDot(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        vx: (rng.nextDouble() - 0.5) * 0.02,
        vy: (rng.nextDouble() - 0.5) * 0.02,
        size: 2 + rng.nextDouble() * 3,
        color: ColorRushGame.gameColors[rng.nextInt(3)],
      ));
    }
    _ticker = createTicker((elapsed) {
      final dt = 1 / 60.0;
      _time += dt;
      for (final dot in _dots) {
        dot.x += dot.vx * dt;
        dot.y += dot.vy * dt;
        if (dot.x < 0 || dot.x > 1) dot.vx = -dot.vx;
        if (dot.y < 0 || dot.y > 1) dot.vy = -dot.vy;
      }
      setState(() {});
    });
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0D0D2B),
              Color(0xFF1A1A3E),
              Color(0xFF0D0D2B),
            ],
          ),
        ),
        child: Stack(
          children: [
            // Floating dots
            ...List.generate(_dots.length, (i) {
              final dot = _dots[i];
              return Positioned(
                left: dot.x * size.width,
                top: dot.y * size.height,
                child: Container(
                  width: dot.size,
                  height: dot.size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: dot.color.withValues(alpha: 0.3),
                  ),
                ),
              );
            }),

            // Content
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Title
                  ShaderMask(
                    shaderCallback: (bounds) {
                      return LinearGradient(
                        colors: [
                          ColorRushGame.gameColors[0],
                          ColorRushGame.gameColors[1],
                          ColorRushGame.gameColors[2],
                        ],
                      ).createShader(bounds);
                    },
                    child: const Text(
                      'COLOR\nRUSH',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 64,
                        fontWeight: FontWeight.bold,
                        height: 1.0,
                        letterSpacing: 8,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Animated color dots
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(3, (i) {
                      final scale = 0.8 + 0.2 * sin(_time * 2 + i * 1.2);
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Transform.scale(
                          scale: scale,
                          child: Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: ColorRushGame.gameColors[i],
                              boxShadow: [
                                BoxShadow(
                                  color: ColorRushGame.gameColors[i]
                                      .withValues(alpha: 0.5),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),

                  const SizedBox(height: 48),

                  // High score
                  if (widget.highScore > 0) ...[
                    Text(
                      'BEST: ${widget.highScore}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 3,
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],

                  // Play button
                  GestureDetector(
                    onTap: widget.onStart,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 48,
                        vertical: 18,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFFE53935),
                            Color(0xFF1E88E5),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color:
                                const Color(0xFF1E88E5).withValues(alpha: 0.3),
                            blurRadius: 16,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: const Text(
                        'PLAY',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 4,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 48),

                  // How to play
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'HOW TO PLAY',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.swipe_vertical,
                              color: Colors.white.withValues(alpha: 0.5),
                              size: 28,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Swipe to match ball\ncolor to the track',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.5),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FloatingDot {
  double x, y, vx, vy, size;
  Color color;

  _FloatingDot({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
  });
}
