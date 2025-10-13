import 'dart:async';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

/// Service for detecting blinks and mouth opening from face tracking data
class BlinkDetectorService {
  // Configuration
  static const double _blinkThreshold = 0.15; // Eye open probability threshold for blink
  static const double _mouthOpenThreshold = 0.4; // Lower threshold for mouth opening detection (via smiling)
  static const Duration _debounceDuration = Duration(milliseconds: 500);

  // State
  DateTime? _lastBlinkTime;
  bool _isBlinking = false;
  bool _isMouthOpen = false;
  final StreamController<BlinkEvent> _blinkController =
      StreamController<BlinkEvent>.broadcast();

  /// Stream of blink/mouth events
  Stream<BlinkEvent> get blinkStream => _blinkController.stream;

  /// Processes face data to detect blinks and mouth opening
  void processEyeData(Face face) {
    _detectBlink(face);
    _detectMouthOpening(face);
  }
  
  /// Detects blinks from eye open probabilities
  void _detectBlink(Face face) {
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
      _onGestureDetected(GestureType.blink);
    }
  }
  
  /// Detects mouth opening from smiling probability (proxy for mouth open)
  void _detectMouthOpening(Face face) {
    final smilingProb = face.smilingProbability;
    
    if (smilingProb == null) {
      return;
    }
    
    // Debug logging - enabled to help diagnose mouth detection
    if (smilingProb > 0.3) { // Only log when there's some facial expression
      print('Smiling probability: ${smilingProb.toStringAsFixed(2)}, isMouthOpen: $_isMouthOpen, threshold: $_mouthOpenThreshold');
    }
    
    // Smiling probability > threshold suggests mouth opening
    // (not perfect but ML Kit doesn't expose mouth open directly)
    if (smilingProb > _mouthOpenThreshold && !_isMouthOpen) {
      _isMouthOpen = true;
      print('Mouth opening detected (smiling: ${smilingProb.toStringAsFixed(2)})');
    }
    
    // Detect mouth closure after being open
    else if (smilingProb <= _mouthOpenThreshold && _isMouthOpen) {
      _isMouthOpen = false;
      print('Mouth closing detected - triggering selection');
      _onGestureDetected(GestureType.mouth);
    }
  }

  /// Handles a detected gesture (blink or mouth opening)
  void _onGestureDetected(GestureType gestureType) {
    final now = DateTime.now();

    // Debounce: ignore if too soon after last gesture
    if (_lastBlinkTime != null) {
      final timeSinceLastGesture = now.difference(_lastBlinkTime!);
      if (timeSinceLastGesture < _debounceDuration) {
        return;
      }
    }

    _lastBlinkTime = now;
    _blinkController.add(BlinkEvent(timestamp: now, gestureType: gestureType));
  }

  /// Resets the detector state
  void reset() {
    _isBlinking = false;
    _isMouthOpen = false;
    _lastBlinkTime = null;
  }

  /// Disposes of resources
  void dispose() {
    _blinkController.close();
  }
}

/// Type of gesture detected
enum GestureType {
  blink,  // Eye blink
  mouth,  // Mouth opening
}

/// Represents a gesture event (blink or mouth opening)
class BlinkEvent {
  final DateTime timestamp;
  final GestureType gestureType;

  BlinkEvent({required this.timestamp, required this.gestureType});

  @override
  String toString() => 'BlinkEvent(timestamp: $timestamp, gestureType: $gestureType)';
}

