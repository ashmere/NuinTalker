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
  
  /// Detects mouth opening using mouth landmarks (vertical distance)
  void _detectMouthOpening(Face face) {
    // Get mouth landmarks
    final mouthBottom = face.landmarks[FaceLandmarkType.mouthBottom];
    final mouthLeft = face.landmarks[FaceLandmarkType.mouthLeft];
    final mouthRight = face.landmarks[FaceLandmarkType.mouthRight];
    
    // Need at least mouth bottom and one side to calculate opening
    if (mouthBottom == null || (mouthLeft == null && mouthRight == null)) {
      return;
    }
    
    // Calculate vertical mouth opening
    // Use the average y position of left and right corners as top reference
    double topY;
    if (mouthLeft != null && mouthRight != null) {
      topY = (mouthLeft.position.y + mouthRight.position.y) / 2;
    } else if (mouthLeft != null) {
      topY = mouthLeft.position.y;
    } else {
      topY = mouthRight!.position.y;
    }
    
    final bottomY = mouthBottom.position.y;
    final mouthHeight = (bottomY - topY).abs();
    
    // Get face height for normalization
    final boundingBox = face.boundingBox;
    final faceHeight = boundingBox.height;
    
    // Normalized mouth opening ratio
    final mouthOpenRatio = mouthHeight / faceHeight;
    
    // Debug logging
    if (mouthOpenRatio > 0.03) { // Only log when there's some opening
      print('Mouth open ratio: ${mouthOpenRatio.toStringAsFixed(3)}, isMouthOpen: $_isMouthOpen, threshold: ${_mouthOpenThreshold.toStringAsFixed(2)}');
    }
    
    // Detect mouth opening (ratio increases above threshold)
    // Typical values: closed ~0.02-0.04, open ~0.08-0.15
    const double openThreshold = 0.06; // Mouth considered open
    
    if (mouthOpenRatio > openThreshold && !_isMouthOpen) {
      _isMouthOpen = true;
      print('🔴 Mouth OPENED (ratio: ${mouthOpenRatio.toStringAsFixed(3)})');
    }
    
    // Detect mouth closing (ratio drops back down)
    else if (mouthOpenRatio < openThreshold && _isMouthOpen) {
      _isMouthOpen = false;
      print('🟢 Mouth CLOSED - triggering selection!');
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

