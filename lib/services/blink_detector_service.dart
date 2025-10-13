import 'dart:async';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

/// Service for detecting blinks from eye tracking data
class BlinkDetectorService {
  // Configuration
  static const double _blinkThreshold = 0.15; // EAR threshold for blink
  static const Duration _debounceDuration = Duration(milliseconds: 500);

  // State
  DateTime? _lastBlinkTime;
  bool _isBlinking = false;
  final StreamController<BlinkEvent> _blinkController =
      StreamController<BlinkEvent>.broadcast();

  /// Stream of blink events
  Stream<BlinkEvent> get blinkStream => _blinkController.stream;

  /// Processes eye open probabilities to detect blinks
  void processEyeData(Face face) {
    final leftEyeOpen = face.leftEyeOpenProbability;
    final rightEyeOpen = face.rightEyeOpenProbability;

    if (leftEyeOpen == null || rightEyeOpen == null) {
      return;
    }

    // Average of both eyes
    final avgEyeOpen = (leftEyeOpen + rightEyeOpen) / 2;

    // Detect blink (eyes closed)
    if (avgEyeOpen < _blinkThreshold && !_isBlinking) {
      _isBlinking = true;
    }
    
    // Detect blink completion (eyes opened after being closed)
    else if (avgEyeOpen >= _blinkThreshold && _isBlinking) {
      _isBlinking = false;
      _onBlinkDetected();
    }
  }

  /// Handles a detected blink
  void _onBlinkDetected() {
    final now = DateTime.now();

    // Debounce: ignore if too soon after last blink
    if (_lastBlinkTime != null) {
      final timeSinceLastBlink = now.difference(_lastBlinkTime!);
      if (timeSinceLastBlink < _debounceDuration) {
        return;
      }
    }

    _lastBlinkTime = now;
    _blinkController.add(BlinkEvent(timestamp: now));
  }

  /// Resets the blink detector state
  void reset() {
    _isBlinking = false;
    _lastBlinkTime = null;
  }

  /// Disposes of resources
  void dispose() {
    _blinkController.close();
  }
}

/// Represents a blink event
class BlinkEvent {
  final DateTime timestamp;

  BlinkEvent({required this.timestamp});

  @override
  String toString() => 'BlinkEvent(timestamp: $timestamp)';
}

