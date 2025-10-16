import 'dart:async';
import 'movement_tracker_service.dart'; // For FaceMesh

/// Service for detecting selection gestures (blinks and mouth opening) from Face Mesh data
class SelectorDetectorService {
  // Configuration
  static const double _blinkThreshold = 0.20; // Eye aspect ratio threshold for blink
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

  /// Processes Face Mesh data to detect blinks and mouth opening
  void processEyeData(FaceMesh mesh) {
    _detectBlink(mesh);
    _detectMouthOpening(mesh);
  }
  
  /// Detects blinks from eye landmark positions (Eye Aspect Ratio)
  void _detectBlink(FaceMesh mesh) {
    final points = mesh.landmarks;
    if (points.isEmpty) return;
    
    try {
      // Calculate Eye Aspect Ratio (EAR) for both eyes
      // Left eye indices: top 159, bottom 145, left 33, right 133
      final leftTop = points[159];
      final leftBottom = points[145];
      final leftLeft = points[33];
      final leftRight = points[133];
      
      final leftVertical = (leftTop['y']! - leftBottom['y']!).abs();
      final leftHorizontal = (leftRight['x']! - leftLeft['x']!).abs();
      final leftEAR = leftHorizontal > 0 ? leftVertical / leftHorizontal : 0.0;
      
      // Right eye indices: top 386, bottom 374, left 362, right 263
      final rightTop = points[386];
      final rightBottom = points[374];
      final rightLeft = points[362];
      final rightRight = points[263];
      
      final rightVertical = (rightTop['y']! - rightBottom['y']!).abs();
      final rightHorizontal = (rightRight['x']! - rightLeft['x']!).abs();
      final rightEAR = rightHorizontal > 0 ? rightVertical / rightHorizontal : 0.0;
      
      // Average both eyes
      final avgEAR = (leftEAR + rightEAR) / 2;
      
      // Detect blink (eyes closed = low EAR)
      if (avgEAR < _blinkThreshold && !_isBlinking) {
        _isBlinking = true;
        print('👁️ BLINK START (EAR: ${avgEAR.toStringAsFixed(3)})');
      }
      // Detect blink completion (eyes opened = high EAR)
      else if (avgEAR >= _blinkThreshold && _isBlinking) {
        _isBlinking = false;
        print('👁️ BLINK END - Selection triggered!');
        _onGestureDetected(GestureType.blink);
      }
    } catch (e) {
      print('⚠️ Error detecting blink: $e');
    }
  }
  
  /// Detects mouth opening using Face Mesh mouth landmarks
  void _detectMouthOpening(FaceMesh mesh) {
    final points = mesh.landmarks;
    if (points.isEmpty) return;
    
    try {
      // MediaPipe mouth landmarks (478-point model)
      // Upper lip: 13 (center top)
      // Lower lip: 14 (center bottom)
      // Left mouth corner: 78
      // Right mouth corner: 308
      
      final upperLip = points[13];
      final lowerLip = points[14];
      final leftCorner = points[78];
      final rightCorner = points[308];
      
      // Calculate mouth opening (vertical distance)
      final mouthHeight = (lowerLip['y']! - upperLip['y']!).abs();
      
      // Calculate mouth width for normalization
      final mouthWidth = (rightCorner['x']! - leftCorner['x']!).abs();
      
      if (mouthWidth == 0) return;
      
      // Mouth aspect ratio (height/width)
      // Closed mouth: ~0.1-0.2, Open mouth: ~0.4-0.8
      final mouthRatio = mouthHeight / mouthWidth;
      
      // Detect mouth opening
      const double openThreshold = 0.35;
      const Duration minOpenDuration = Duration(milliseconds: 200);
      
      final now = DateTime.now();
      
      if (mouthRatio > openThreshold) {
        if (!_isMouthOpen) {
          _isMouthOpen = true;
          _mouthOpenStartTime = now;
          print('🔴 Mouth OPENED (ratio: ${mouthRatio.toStringAsFixed(3)})');
        }
      }
      else if (mouthRatio < openThreshold && _isMouthOpen) {
        // Mouth closed - check if it was open long enough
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
    } catch (e) {
      print('⚠️ Error detecting mouth opening: $e');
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
