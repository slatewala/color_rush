import 'dart:ui';

class TrackSegment {
  final Color color;
  final int colorIndex;
  double startX;
  final double width;

  TrackSegment({
    required this.color,
    required this.colorIndex,
    required this.startX,
    required this.width,
  });

  double get endX => startX + width;
}
