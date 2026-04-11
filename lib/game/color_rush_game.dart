import 'dart:math';
import 'dart:ui';

import 'package:color_rush/game/track_segment.dart';

class ColorRushGame {
  static const List<Color> gameColors = [
    Color(0xFFE53935), // Red
    Color(0xFF1E88E5), // Blue
    Color(0xFF43A047), // Green
  ];

  // Ball position (fixed X ratio on screen)
  static const double ballScreenRatio = 0.18; // further left = more preview of upcoming track
  static const double ballRadius = 20.0;
  static const double trackHeight = 120.0;

  // Speed
  double _baseSpeed = 200.0;
  static const double _speedIncrement = 5.0;
  static const int _speedStageInterval = 10;

  // State
  int _ballColorIndex = 0;
  int _score = 0;
  int _segmentsSurvived = 0;
  bool _gameOver = false;
  bool _started = false;
  double _scrollOffset = 0.0;

  // Grace period: when entering a new color segment, allow time to react
  double _graceTimer = 0.0;
  static const double _graceDuration = 0.35; // 350ms grace on segment transitions
  int? _lastSegmentColorIndex; // track which segment we were on last frame

  // Segments
  final List<TrackSegment> _segments = [];
  int _seedCounter = 0;

  // Crash effects
  double _shakeAmount = 0.0;
  double _shakeDuration = 0.0;
  List<Particle> _particles = [];

  // Parallax dots
  final List<ParallaxDot> _parallaxDots = [];

  // Callbacks
  void Function()? onCrash;
  void Function(int score)? onScoreChanged;
  void Function(int stage)? onLevelUp;

  // Getters
  int get ballColorIndex => _ballColorIndex;
  Color get ballColor => gameColors[_ballColorIndex];
  int get score => _score;
  bool get gameOver => _gameOver;
  bool get started => _started;
  double get scrollOffset => _scrollOffset;
  List<TrackSegment> get segments => _segments;
  double get shakeAmount => _shakeAmount;
  List<Particle> get particles => _particles;
  List<ParallaxDot> get parallaxDots => _parallaxDots;

  double get currentSpeed {
    return _baseSpeed + (_segmentsSurvived ~/ _speedStageInterval) * _speedIncrement;
  }

  int _availableColors(int stage) {
    if (stage < 10) return 2;
    return 3;
  }

  double _segmentWidth(int stage) {
    final rng = Random(_seedCounter + stage * 7);
    if (stage < 8) {
      return 500.0 + rng.nextDouble() * 300.0; // 500-800 (very long, easy start)
    } else if (stage < 20) {
      return 350.0 + rng.nextDouble() * 250.0; // 350-600
    } else if (stage < 35) {
      return 200.0 + rng.nextDouble() * 200.0; // 200-400
    } else if (stage < 50) {
      return 120.0 + rng.nextDouble() * 130.0; // 120-250
    } else {
      return 80.0 + rng.nextDouble() * 100.0; // 80-180
    }
  }

  void init(double screenWidth, double screenHeight) {
    _ballColorIndex = 0;
    _score = 0;
    _segmentsSurvived = 0;
    _gameOver = false;
    _started = true;
    _scrollOffset = 0.0;
    _baseSpeed = 150.0;
    _shakeAmount = 0.0;
    _shakeDuration = 0.0;
    _graceTimer = 0.0;
    _lastSegmentColorIndex = null;
    _particles = [];
    _segments.clear();
    _seedCounter = DateTime.now().millisecondsSinceEpoch;

    _initParallaxDots(screenWidth, screenHeight);
    _generateInitialSegments(screenWidth);
  }

  void _initParallaxDots(double screenWidth, double screenHeight) {
    _parallaxDots.clear();
    final rng = Random(42);
    for (int i = 0; i < 60; i++) {
      _parallaxDots.add(ParallaxDot(
        x: rng.nextDouble() * screenWidth,
        y: rng.nextDouble() * screenHeight,
        size: 1.0 + rng.nextDouble() * 2.5,
        speed: 0.1 + rng.nextDouble() * 0.4,
        opacity: 0.2 + rng.nextDouble() * 0.5,
      ));
    }
  }

  void _generateInitialSegments(double screenWidth) {
    // Start with ball's color for the first segment
    double currentX = 0;
    for (int i = 0; i < 20; i++) {
      final seg = _createSegment(currentX, i);
      _segments.add(seg);
      currentX = seg.endX;
    }
  }

  TrackSegment _createSegment(double startX, int stageIndex) {
    final rng = Random(_seedCounter + stageIndex * 13 + 37);
    final numColors = _availableColors(stageIndex);
    int colorIdx = rng.nextInt(numColors);

    // Ensure first segment matches ball color
    if (stageIndex == 0) {
      colorIdx = _ballColorIndex;
    }

    // Ensure consecutive segments have DIFFERENT colors so transitions are visible
    if (_segments.isNotEmpty) {
      final prevColor = _segments.last.colorIndex;
      int attempts = 0;
      while (colorIdx == prevColor && attempts < 10) {
        colorIdx = rng.nextInt(numColors);
        attempts++;
      }
    }

    final width = _segmentWidth(stageIndex);

    return TrackSegment(
      color: gameColors[colorIdx],
      colorIndex: colorIdx,
      startX: startX,
      width: width,
    );
  }

  void swipeUp() {
    if (_gameOver) return;
    final maxIdx = _availableColors(_segmentsSurvived) - 1;
    _ballColorIndex = (_ballColorIndex + 1) % (maxIdx + 1);
  }

  void swipeDown() {
    if (_gameOver) return;
    final maxIdx = _availableColors(_segmentsSurvived) - 1;
    _ballColorIndex = (_ballColorIndex - 1 + maxIdx + 1) % (maxIdx + 1);
  }

  void update(double dt, double screenWidth, double screenHeight) {
    if (_gameOver || !_started) return;

    // Update scroll
    final speed = currentSpeed;
    final dx = speed * dt;
    _scrollOffset += dx;

    // Move all segments left
    for (final seg in _segments) {
      seg.startX -= dx;
    }

    // Update parallax dots
    for (final dot in _parallaxDots) {
      dot.x -= dx * dot.speed;
      if (dot.x < -10) {
        dot.x = screenWidth + 10;
      }
    }

    // Ball screen position
    final ballX = screenWidth * ballScreenRatio;
    final trackY = screenHeight / 2;

    // Find current segment under ball
    TrackSegment? currentSeg;
    for (final seg in _segments) {
      if (seg.startX <= ballX && seg.endX > ballX) {
        currentSeg = seg;
        break;
      }
    }

    // Grace period logic: when entering a new segment, give time to react
    if (_graceTimer > 0) {
      _graceTimer -= dt;
    }

    if (currentSeg != null) {
      // Detect segment transition — reset grace timer
      if (_lastSegmentColorIndex != null &&
          currentSeg.colorIndex != _lastSegmentColorIndex) {
        _graceTimer = _graceDuration;
      }
      _lastSegmentColorIndex = currentSeg.colorIndex;

      // Only check collision AFTER grace period expires
      if (currentSeg.colorIndex != _ballColorIndex && _graceTimer <= 0) {
        _triggerCrash(ballX, trackY);
        return;
      }
    }

    // Track scoring: count segments the ball has fully passed
    _updateScore(ballX);

    // Remove segments that are fully off-screen left
    _segments.removeWhere((seg) => seg.endX < -100);

    // Generate more segments if needed
    _ensureSegments(screenWidth);

    // Update shake
    if (_shakeDuration > 0) {
      _shakeDuration -= dt;
      if (_shakeDuration <= 0) {
        _shakeAmount = 0;
        _shakeDuration = 0;
      }
    }

    // Update particles
    _updateParticles(dt);
  }

  void _updateScore(double ballX) {
    // Each frame, if the first segment's endX < ballX, it's been passed
    while (_segments.isNotEmpty && _segments.first.endX < ballX) {
      _segmentsSurvived++;
      _score = _segmentsSurvived;
      _segments.removeAt(0);
      onScoreChanged?.call(_score);

      // Level up every 25 stages
      if (_segmentsSurvived % 25 == 0) {
        onLevelUp?.call(_segmentsSurvived);
      }
    }
  }

  void _triggerCrash(double ballX, double trackY) {
    _gameOver = true;
    _shakeAmount = 12.0;
    _shakeDuration = 0.5;

    // Create particles
    final rng = Random();
    _particles = List.generate(30, (i) {
      final angle = rng.nextDouble() * 2 * pi;
      final speed = 100.0 + rng.nextDouble() * 300.0;
      return Particle(
        x: ballX,
        y: trackY - trackHeight / 2 + ballRadius,
        vx: cos(angle) * speed,
        vy: sin(angle) * speed,
        life: 0.5 + rng.nextDouble() * 0.5,
        maxLife: 0.5 + rng.nextDouble() * 0.5,
        color: ballColor,
        size: 3.0 + rng.nextDouble() * 5.0,
      );
    });

    onCrash?.call();
  }

  void _updateParticles(double dt) {
    for (final p in _particles) {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += 400 * dt; // gravity
      p.life -= dt;
    }
    _particles.removeWhere((p) => p.life <= 0);
  }

  void _ensureSegments(double screenWidth) {
    // Make sure we always have segments covering well past the screen
    final rightEdge = screenWidth + 500;
    while (_segments.isEmpty ||
        _segments.last.endX < rightEdge) {
      final lastEnd =
          _segments.isEmpty ? 0.0 : _segments.last.endX;
      final nextStage = _segmentsSurvived + _segments.length;
      final seg = _createSegment(lastEnd, nextStage);
      _segments.add(seg);
    }
  }

  void updatePostGameOver(double dt) {
    // Continue shake and particles after game over
    if (_shakeDuration > 0) {
      _shakeDuration -= dt;
      if (_shakeDuration <= 0) {
        _shakeAmount = 0;
        _shakeDuration = 0;
      }
    }
    _updateParticles(dt);
  }

  void reset() {
    _gameOver = false;
    _started = false;
  }
}

class Particle {
  double x, y, vx, vy, life, maxLife, size;
  Color color;

  Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.maxLife,
    required this.color,
    required this.size,
  });

  double get opacity => (life / maxLife).clamp(0.0, 1.0);
}

class ParallaxDot {
  double x, y, size, speed, opacity;

  ParallaxDot({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.opacity,
  });
}
