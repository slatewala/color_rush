import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'package:color_rush/game/color_rush_game.dart';
import 'package:color_rush/services/score_service.dart';
import 'package:color_rush/services/sound_service.dart';
import 'package:color_rush/ui/rush_painter.dart';
import 'package:color_rush/ui/start_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  final ColorRushGame _game = ColorRushGame();
  late Ticker _ticker;
  Duration _lastTick = Duration.zero;
  bool _showGameOver = false;
  int _highScore = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _loadHighScore();
    _setupCallbacks();
  }

  void _setupCallbacks() {
    _game.onCrash = () {
      SoundService.instance.playFail();
      Future.delayed(const Duration(milliseconds: 300), () {
        SoundService.instance.playGameOver();
      });
      ScoreService.saveHighScore(_game.score);
      _loadHighScore();
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) {
          setState(() => _showGameOver = true);
        }
      });
    };

    _game.onScoreChanged = (score) {
      // Score updated
    };

    _game.onLevelUp = (stage) {
      SoundService.instance.playLevelUp();
    };
  }

  Future<void> _loadHighScore() async {
    final hs = await ScoreService.getHighScore();
    if (mounted) {
      setState(() => _highScore = hs);
    }
  }

  void _startGame() {
    final size = MediaQuery.of(context).size;
    _game.init(size.width, size.height);
    _showGameOver = false;
    _lastTick = Duration.zero;
    _ticker.stop();
    _ticker.start();
    setState(() {});
  }

  void _onTick(Duration elapsed) {
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }
    final dt = (elapsed - _lastTick).inMicroseconds / 1000000.0;
    _lastTick = elapsed;

    // Clamp dt to prevent huge jumps
    final clampedDt = dt.clamp(0.0, 0.05);

    if (_game.gameOver) {
      _game.updatePostGameOver(clampedDt);
    } else {
      final size = MediaQuery.of(context).size;
      _game.update(clampedDt, size.width, size.height);
    }

    setState(() {});
  }

  void _handleVerticalDragEnd(DragEndDetails details) {
    if (_game.gameOver || !_game.started) return;

    final velocity = details.primaryVelocity ?? 0;
    if (velocity < -100) {
      // Swipe up
      _game.swipeUp();
      SoundService.instance.playTap();
    } else if (velocity > 100) {
      // Swipe down
      _game.swipeDown();
      SoundService.instance.playTap();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_game.started) {
      return StartScreen(
        highScore: _highScore,
        onStart: _startGame,
      );
    }

    return Scaffold(
      body: GestureDetector(
        onVerticalDragEnd: _handleVerticalDragEnd,
        child: Stack(
          children: [
            // Game canvas
            CustomPaint(
              painter: RushPainter(
                game: _game,
                screenWidth: MediaQuery.of(context).size.width,
                screenHeight: MediaQuery.of(context).size.height,
              ),
              size: MediaQuery.of(context).size,
            ),

            // Swipe hint
            if (_game.score == 0 && !_game.gameOver)
              Positioned(
                bottom: 100,
                left: 0,
                right: 0,
                child: Center(
                  child: Text(
                    'SWIPE UP / DOWN TO CHANGE COLOR',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ),

            // Game over overlay
            if (_showGameOver) _buildGameOverOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildGameOverOverlay() {
    final isNewHighScore = _game.score >= _highScore && _game.score > 0;

    return Container(
      color: Colors.black.withValues(alpha: 0.7),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'CRASH!',
              style: TextStyle(
                color: Color(0xFFE53935),
                fontSize: 48,
                fontWeight: FontWeight.bold,
                letterSpacing: 4,
                shadows: [
                  Shadow(
                    color: Color(0xFFE53935),
                    blurRadius: 20,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Stage ${_game.score}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            if (isNewHighScore)
              const Text(
                'NEW BEST!',
                style: TextStyle(
                  color: Color(0xFFFFD740),
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              )
            else
              Text(
                'Best: $_highScore',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 18,
                ),
              ),
            const SizedBox(height: 40),
            GestureDetector(
              onTap: _startGame,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E88E5),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1E88E5).withValues(alpha: 0.4),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Text(
                  'PLAY AGAIN',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () {
                _ticker.stop();
                _game.reset();
                setState(() => _showGameOver = false);
              },
              child: Text(
                'MENU',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
