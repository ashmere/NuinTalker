import 'dart:async';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

/// Service for detecting selection gestures (blinks and mouth opening) from face tracking data
class SelectorDetectorService {
  // Configuration
  static const double _blinkThreshold = 0.15; // Eye open probability threshold for blink
  static const double _mouthOpenThreshold = 0.4; // Lower threshold for mouth opening detection (via smiling)
  static const Duration _debounceDuration = Duration(milliseconds: 500);

  // State
  DateTime? _lastBlinkTime;
  bool _isBlinking = false;
  bool _isMouthOpen = false;
  DateTime? _mouthOpenStartTime;
  final StreamController<SelectorEvent> _selectorController =
      StreamController<SelectorEvent>.broadcast();

  /// Stream of selection gesture events (blink/mouth)
  Stream<SelectorEvent> get selectorStream => _selectorController.stream;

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
  
  /// Detects mouth opening using available mouth landmarks
  void _detectMouthOpening(Face face) {
    // ML Kit provides limited landmarks. Try using bottomMouth if available
    // Available landmarks: leftEye, rightEye, noseBase, leftCheek, rightCheek, 
    // leftMouth, rightMouth, bottomMouth (maybe)
    final bottomMouth = face.landmarks[FaceLandmarkType.bottomMouth];
    final leftMouth = face.landmarks[FaceLandmarkType.leftMouth];
    final rightMouth = face.landmarks[FaceLandmarkType.rightMouth];
    
    // Need at least bottom and one side to calculate opening
    if (bottomMouth == null || (leftMouth == null && rightMouth == null)) {
      // Fallback to smiling probability if landmarks not available
      _detectMouthOpeningFromSmiling(face);
      return;
    }
    
    // Calculate vertical mouth opening
    double topY;
    if (leftMouth != null && rightMouth != null) {
      topY = (leftMouth.position.y.toDouble() + rightMouth.position.y.toDouble()) / 2;
    } else if (leftMouth != null) {
      topY = leftMouth.position.y.toDouble();
    } else {
      topY = rightMouth!.position.y.toDouble();
    }
    
    final bottomY = bottomMouth.position.y.toDouble();
    final mouthHeight = (bottomY - topY).abs();
    
    // Get face height for normalization
    final boundingBox = face.boundingBox;
    final faceHeight = boundingBox.height;
    
    // Normalized mouth opening ratio
    final mouthOpenRatio = mouthHeight / faceHeight;
    
    // Detect mouth opening (ratio increases above threshold)
    // Increased threshold to 0.10 to prevent breathing from triggering
    // Typical values: closed ~0.02-0.04, breathing ~0.05-0.07, deliberate open ~0.10-0.15
    const double openThreshold = 0.10;
    const Duration minOpenDuration = Duration(milliseconds: 300); // Must be open for 300ms
    
    final now = DateTime.now();
    
    if (mouthOpenRatio > openThreshold) {
      if (!_isMouthOpen) {
        _isMouthOpen = true;
        _mouthOpenStartTime = now;
        print('🔴 Mouth OPENED (ratio: ${mouthOpenRatio.toStringAsFixed(3)})');
      }
    }
    else if (mouthOpenRatio < openThreshold && _isMouthOpen) {
      // Check if mouth was open long enough to be intentional
      if (_mouthOpenStartTime != null) {
        final openDuration = now.difference(_mouthOpenStartTime!);
        if (openDuration >= minOpenDuration) {
          print('🟢 Mouth CLOSED - triggering selection! (open for ${openDuration.inMilliseconds}ms)');
          _onGestureDetected(GestureType.mouth);
        } else {
          print('⚪ Mouth closed too quickly (${openDuration.inMilliseconds}ms) - ignoring');
        }
      }
      _isMouthOpen = false;
      _mouthOpenStartTime = null;
    }
  }
  
  /// Fallback: detect mouth opening from smiling probability
  void _detectMouthOpeningFromSmiling(Face face) {
    final smilingProb = face.smilingProbability;
    if (smilingProb == null) return;
    
    // Higher threshold and duration requirement for smiling detection too
    const double openThreshold = 0.5;
    const Duration minOpenDuration = Duration(milliseconds: 300);
    
    final now = DateTime.now();
    
    if (smilingProb > openThreshold) {
      if (!_isMouthOpen) {
        _isMouthOpen = true;
        _mouthOpenStartTime = now;
        print('🔴 Mouth OPENED via smiling (${smilingProb.toStringAsFixed(2)})');
      }
    }
    else if (smilingProb <= openThreshold && _isMouthOpen) {
      // Check if mouth was open long enough to be intentional
      if (_mouthOpenStartTime != null) {
        final openDuration = now.difference(_mouthOpenStartTime!);
        if (openDuration >= minOpenDuration) {
          print('🟢 Mouth CLOSED - triggering selection! (open for ${openDuration.inMilliseconds}ms)');
          _onGestureDetected(GestureType.mouth);
        } else {
          print('⚪ Mouth closed too quickly (${openDuration.inMilliseconds}ms) - ignoring');
        }
      }
      _isMouthOpen = false;
      _mouthOpenStartTime = null;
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
    _selectorController.add(SelectorEvent(timestamp: now, gestureType: gestureType));
  }

  /// Resets the detector state
  void reset() {
    _isBlinking = false;
    _isMouthOpen = false;
    _lastBlinkTime = null;
    _mouthOpenStartTime = null;
  }

  /// Disposes of resources
  void dispose() {
    _selectorController.close();
  }
}

/// Type of selection gesture detected
enum GestureType {
  blink,  // Eye blink
  mouth,  // Mouth opening/closing
}

/// Represents a selection gesture event (blink or mouth opening)
class SelectorEvent {
  final DateTime timestamp;
  final GestureType gestureType;

  SelectorEvent({required this.timestamp, required this.gestureType});

  @override
  String toString() => 'SelectorEvent(timestamp: $timestamp, gestureType: $gestureType)';
}

