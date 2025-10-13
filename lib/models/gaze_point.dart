/// Represents a gaze point on the screen from eye tracking
class GazePoint {
  final double x;
  final double y;
  final DateTime timestamp;
  final double confidence;

  const GazePoint({
    required this.x,
    required this.y,
    required this.timestamp,
    this.confidence = 1.0,
  });

  /// Creates a copy with optional field updates
  GazePoint copyWith({
    double? x,
    double? y,
    DateTime? timestamp,
    double? confidence,
  }) {
    return GazePoint(
      x: x ?? this.x,
      y: y ?? this.y,
      timestamp: timestamp ?? this.timestamp,
      confidence: confidence ?? this.confidence,
    );
  }

  /// Checks if this gaze point is within a rectangular region
  bool isWithinBounds(double left, double top, double right, double bottom) {
    return x >= left && x <= right && y >= top && y <= bottom;
  }

  /// Calculates distance to another gaze point
  double distanceTo(GazePoint other) {
    final dx = x - other.x;
    final dy = y - other.y;
    return dx * dx + dy * dy; // Squared distance for performance
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is GazePoint &&
        other.x == x &&
        other.y == y &&
        other.timestamp == timestamp &&
        other.confidence == confidence;
  }

  @override
  int get hashCode {
    return x.hashCode ^
        y.hashCode ^
        timestamp.hashCode ^
        confidence.hashCode;
  }

  @override
  String toString() {
    return 'GazePoint(x: ${x.toStringAsFixed(2)}, y: ${y.toStringAsFixed(2)}, confidence: ${confidence.toStringAsFixed(2)})';
  }
}

