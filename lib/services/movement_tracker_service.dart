import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import '../models/gaze_point.dart';
import '../models/aac_config.dart';
import 'kalman_filter.dart';

/// Service for movement tracking using native MediaPipe with 478 landmarks (including iris)
///
/// This directly interfaces with native MediaPipe via platform channels,
/// providing TRUE iris tracking that the ML Kit wrappers don't expose.
class MovementTrackerService {
  static const platform = MethodChannel('nuintalker.com/mediapipe');

  bool _isDisposed = false;
  bool _isInitialized = false;

  final StreamController<GazePoint?> _gazeController =
      StreamController<GazePoint?>.broadcast();

  /// Whether the service has been initialized
  bool get isInitialized => _isInitialized;

  /// Stream of gaze points
  Stream<GazePoint?> get gazeStream => _gazeController.stream;

  // Calibration offsets (set by calibration screen)
  double _calibrationOffsetX = 0.0;
  double _calibrationOffsetY = 0.0;

  // Reference face size for distance normalization

  // Debug: Store recent raw iris measurements for logging
  final List<Map<String, double>> _recentIrisMeasurements = [];
  static const int _maxIrisMeasurements = 10;

  // Running average for eye dimensions (100 frames for stability)
  final List<double> _eyeWidthHistory = [];
  final List<double> _eyeHeightHistory = [];
  static const int _maxEyeHistoryFrames = 100;
  double _avgEyeWidth = 0.02; // Default fallback
  double _avgEyeHeight = 0.006; // Default fallback

  // Frame filtering
  static const double _minEyeHeight =
      0.003; // Skip frames with smaller eye height (blink/squint)

  // Store previous gaze point to return when skipping bad frames
  GazePoint? _previousGazePoint;

  // Kalman filter for predictive smoothing (like hybrid-gazing)
  late KalmanFilter _kalmanFilter;

  // EMA (Exponential Moving Average) state for additional smoothing
  double _emaX = 0.5;
  double _emaY = 0.5;
  static const double _emaAlpha =
      0.6; // Weight for new values (0-1) - Higher = more responsive

  // Previous iris position for delta tracking (like a mouse)
  double? _previousIrisX;
  double? _previousIrisY;

  /// Sets calibration offset (from calibration screen)
  void setCalibrationOffset(double offsetX, double offsetY) {
    _calibrationOffsetX = offsetX;
    _calibrationOffsetY = offsetY;

    // Reset Kalman filter after calibration to prevent stuck states
    _kalmanFilter = KalmanFilter(
      initialX: 0.5,
      initialY: 0.5,
      processNoise: 0.1, // Allow model to change more (less smooth)
      measurementNoise: 2.0, // Trust measurements (more responsive)
    );
    _emaX = 0.5;
    _emaY = 0.5;

    print('📍 Calibration set: offset($offsetX, $offsetY), Kalman/EMA reset');
  }

  /// Resets calibration to default
  void resetCalibration() {
    _calibrationOffsetX = 0.0;
    _calibrationOffsetY = 0.0;
    print('🔄 Calibration reset');
  }

  /// Resets tracking state to screen center (for delta tracking)
  void resetTracking() {
    // Reset Kalman filter to screen center
    _kalmanFilter = KalmanFilter(
      initialX: 0.5,
      initialY: 0.5,
      processNoise: 0.1, // Allow model to change more (less smooth)
      measurementNoise: 2.0, // Trust measurements (more responsive)
    );

    // Reset EMA to screen center
    _emaX = 0.5;
    _emaY = 0.5;

    // Reset delta tracking state
    _previousIrisX = null;
    _previousIrisY = null;

    // Clear previous gaze point
    _previousGazePoint = null;

    print('🔄 Tracking state reset to screen center');
  }

  /// Gets current calibration offset
  Map<String, double> getCalibrationOffset() {
    return {'x': _calibrationOffsetX, 'y': _calibrationOffsetY};
  }

  /// Gets recent iris measurements for debugging
  List<Map<String, double>> getRecentIrisMeasurements() {
    return List.from(_recentIrisMeasurements);
  }

  /// Creates a movement tracker service with native MediaPipe
  MovementTrackerService() {
    print('🚀 Initializing native MediaPipe Face Landmarker...');

    // Initialize Kalman filter with screen center
    // Higher process noise = allow more change, less smooth
    // Lower measurement noise = trust measurements more, more responsive
    _kalmanFilter = KalmanFilter(
      initialX: 0.5,
      initialY: 0.5,
      processNoise: 0.1, // Allow model to change more (less smooth)
      measurementNoise: 2.0, // Trust measurements (more responsive)
    );
  }

  /// Initializes MediaPipe on native side
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      final result = await platform.invokeMethod('initialize');
      _isInitialized = result == true;

      if (_isInitialized) {
        print(
          '✨ Native MediaPipe initialized successfully with 478 landmarks + iris!',
        );
      } else {
        print('⚠️ MediaPipe initialization returned false');
      }
    } catch (e) {
      print('❌ Failed to initialize MediaPipe: $e');
      _isInitialized = false;
    }
  }

  /// Processes a camera image and detects face mesh with iris
  Future<List<FaceMesh>> detectFaces(CameraImage image) async {
    if (_isDisposed || !_isInitialized) return [];

    try {
      // Convert camera image to format for platform channel
      final imageData = {
        'bytes': _concatenatePlanes(image.planes),
        'width': image.width,
        'height': image.height,
        'rotation': 0, // Handle rotation if needed
      };

      final result = await platform.invokeMethod('processImage', imageData);

      if (result == null) return [];

      final Map<String, dynamic> resultMap = Map<String, dynamic>.from(
        result as Map,
      );
      final List<dynamic> faces = resultMap['faces'] as List<dynamic>;

      return faces
          .map(
            (face) => FaceMesh.fromMap(Map<String, dynamic>.from(face as Map)),
          )
          .toList();
    } catch (e) {
      print('MediaPipe error: $e');
      return [];
    }
  }

  /// Concatenates camera image planes into single byte array
  Uint8List _concatenatePlanes(List<Plane> planes) {
    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in planes) {
      allBytes.putUint8List(plane.bytes);
    }
    return allBytes.done().buffer.asUint8List();
  }

  /// Calculates gaze point from face mesh using REAL iris tracking
  ///
  /// This is what we've been waiting for - actual iris position within the eye!
  /// MediaPipe provides 478 landmarks including:
  /// - 468 face landmarks
  /// - 5 landmarks per iris (10 total for both eyes)
  ///
  /// [movementMethod] determines tracking mode: eye or head
  /// [sensitivity] controls cursor movement intensity (0.5 to 5.0, default 2.0)
  GazePoint? calculateGazePoint(
    FaceMesh mesh,
    int screenWidth,
    int screenHeight, {
    MovementMethod movementMethod = MovementMethod.eye,
    double sensitivity = 2.0,
  }) {
    final points = mesh.landmarks;

    if (points.isEmpty) return null;

    // Get face bounding information
    final allX = points.map((p) => p['x'] as double).toList();
    final allY = points.map((p) => p['y'] as double).toList();
    final minX = allX.reduce((a, b) => a < b ? a : b);
    final maxX = allX.reduce((a, b) => a > b ? a : b);
    final minY = allY.reduce((a, b) => a < b ? a : b);
    final maxY = allY.reduce((a, b) => a > b ? a : b);

    final faceWidth = (maxX - minX).abs();
    final faceHeight = (maxY - minY).abs();
    final faceCenterX = (minX + maxX) / 2;
    final faceCenterY = (minY + maxY) / 2;

    // Calculate HEAD POSE early (so it can be included in debug logs)
    final noseTip = points[1];
    final headYawEstimate = (noseTip['x']! - faceCenterX) / faceWidth;
    final headPitchEstimate = (noseTip['y']! - faceCenterY) / faceHeight;

    double baseX, baseY;
    double fineAdjustX = 0.0, fineAdjustY = 0.0;

    if (movementMethod == MovementMethod.eye && points.length >= 478) {
      // Eye Contour Averaging Approach
      // Uses multiple eyelid landmarks for stable eye bounds

      if (points.length < 478) {
        print('⚠️ Not enough landmarks: ${points.length}/478');
        baseX = 0.5;
        baseY = 0.5;
        fineAdjustX = 0.0;
        fineAdjustY = 0.0;
      } else {
        // Get eye corners for frame filtering only (detect blinks/squints)
        final rightEyeInner = points[362]; // Inner corner (toward nose)
        final rightEyeOuter = points[263]; // Outer corner (toward temple)

        // Calculate eye width from stable corners (for bad frame detection)
        final currentEyeWidth = (rightEyeInner['x']! - rightEyeOuter['x']!)
            .abs();

        // Calculate eye height using FIXED 2:1 aspect ratio (for bad frame detection)
        final currentEyeHeight = currentEyeWidth / 2.0;

        // Filter out bad frames (blinks/squints cause division by near-zero)
        if (currentEyeHeight >= _minEyeHeight && currentEyeWidth > 0.005) {
          // Valid frame - add to running average and calculate iris position
          _eyeWidthHistory.add(currentEyeWidth);
          _eyeHeightHistory.add(currentEyeHeight);

          if (_eyeWidthHistory.length > _maxEyeHistoryFrames) {
            _eyeWidthHistory.removeAt(0);
            _eyeHeightHistory.removeAt(0);
          }

          // Calculate running averages
          _avgEyeWidth =
              _eyeWidthHistory.reduce((a, b) => a + b) /
              _eyeWidthHistory.length;
          _avgEyeHeight =
              _eyeHeightHistory.reduce((a, b) => a + b) /
              _eyeHeightHistory.length;

          // Get iris position
          final rightIris =
              points[473]; // Right iris center (MediaPipe landmark 473)
          final rightIrisX = rightIris['x']!; // Normalized 0-1 in camera image
          final rightIrisY = rightIris['y']!;

          // DELTA TRACKING APPROACH (like a mouse/trackpad)
          // Track CHANGES in iris position, not absolute position
          // This works for handheld where iris is naturally off-center

          // For debug logging (absolute positions)
          final irisRelativeX = rightIrisX;
          final irisRelativeY = rightIrisY;

          // Initialize previous position on first frame
          if (_previousIrisX == null || _previousIrisY == null) {
            _previousIrisX = rightIrisX;
            _previousIrisY = rightIrisY;
            // Use current Kalman state as starting point
            baseX = _kalmanFilter.position[0];
            baseY = _kalmanFilter.position[1];
          } else {
            // Calculate delta (change) in iris position
            final deltaX = rightIrisX - _previousIrisX!;
            final deltaY = rightIrisY - _previousIrisY!;

            // Apply delta with LOW sensitivity for FINE adjustments only
            // 15x for handheld: 0.001 iris movement = 0.015 screen movement (1.5%)
            // Head pose handles coarse movement, iris provides precision
            final deltaSensitivity = 15.0 * sensitivity;

            // Update position based on delta (relative movement)
            baseX = _kalmanFilter.position[0] + (deltaX * deltaSensitivity);
            baseY = _kalmanFilter.position[1] + (deltaY * deltaSensitivity);
          }

          // Update previous iris position for next frame
          _previousIrisX = rightIrisX;
          _previousIrisY = rightIrisY;

          // Store for debug logging (including head pose data)
          _recentIrisMeasurements.add({
            'rightIrisPosX': irisRelativeX,
            'rightIrisPosY': irisRelativeY,
            'eyeWidth': _avgEyeWidth,
            'eyeHeight': _avgEyeHeight,
            'currentEyeWidth': currentEyeWidth,
            'currentEyeHeight': currentEyeHeight,
            'headYaw': headYawEstimate,
            'headPitch': headPitchEstimate,
            'timestamp': DateTime.now().millisecondsSinceEpoch.toDouble(),
          });
          if (_recentIrisMeasurements.length > _maxIrisMeasurements) {
            _recentIrisMeasurements.removeAt(0);
          }

          // Debug logging
          if (DateTime.now().millisecond < 100) {
            print(
              '👁️ CORNERS: Iris=(${irisRelativeX.toStringAsFixed(3)}, ${irisRelativeY.toStringAsFixed(3)}) '
              'Eye=(${_avgEyeWidth.toStringAsFixed(4)} x ${_avgEyeHeight.toStringAsFixed(4)}) '
              'Stable=${_eyeWidthHistory.length}/100',
            );
          }

          // Delta tracking already set baseX/baseY above
          // No additional adjustment needed
          fineAdjustX = 0.0;
          fineAdjustY = 0.0;
        } else {
          // Bad frame - return previous gaze point if available
          if (DateTime.now().millisecond < 50) {
            print(
              '⚠️ Skipped bad frame: eye=${currentEyeWidth.toStringAsFixed(4)} x ${currentEyeHeight.toStringAsFixed(4)}',
            );
          }

          // Use previous gaze point if available, otherwise center
          if (_previousGazePoint != null) {
            // Convert previous screen coords back to normalized (0-1)
            baseX = _previousGazePoint!.x / screenWidth;
            baseY = _previousGazePoint!.y / screenHeight;
          } else {
            baseX = 0.5;
            baseY = 0.5;
          }

          fineAdjustX = 0.0;
          fineAdjustY = 0.0;
        }
      }
    } else if (movementMethod == MovementMethod.eye) {
      // Fallback if iris data not available (shouldn't happen with native MediaPipe)
      print('⚠️ Only ${points.length} landmarks - iris tracking unavailable!');
      baseX = 0.5;
      baseY = 0.5;
    } else {
      // Pure head tracking mode
      baseX = 0.5;
      baseY = 0.5;
    }

    // HEAD POSE TRACKING - PRIMARY MOVEMENT for handheld devices
    // For handheld AAC: Head pose provides coarse movement, iris provides fine adjustment
    // This hybrid approach works because head movements are more significant than iris on handheld
    double headOffsetX = 0.0;
    double headOffsetY = 0.0;

    if (movementMethod == MovementMethod.eye || points.length < 478) {
      // Head pose already calculated above for debug logging
      // High sensitivity for primary coarse movement (main navigation method)
      final headSensitivity = sensitivity * 1.5;
      headOffsetX =
          headYawEstimate *
          headSensitivity; // Positive yaw = look right = move right
      headOffsetY =
          -headPitchEstimate *
          headSensitivity; // Positive pitch = look up = move up (negative Y)
    }

    // HYBRID APPROACH: Head pose (coarse) + Iris delta (fine)
    // - Head pose (1.5x sensitivity): Primary navigation for handheld
    // - Iris delta (15x sensitivity): Fine adjustments and precision targeting
    // NOTE: Skip calibration offsets for delta tracking (incompatible with relative movement)
    final rawGazeX = baseX + headOffsetX + fineAdjustX;
    final rawGazeY = baseY + headOffsetY + fineAdjustY;

    // CRITICAL FIX: Apply bounds BEFORE smoothing to prevent off-screen accumulation
    // Clamp to normalized screen coordinates (0.0 to 1.0)
    // This ensures Kalman and EMA only track valid on-screen positions
    final boundedGazeX = rawGazeX.clamp(0.0, 1.0);
    final boundedGazeY = rawGazeY.clamp(0.0, 1.0);

    // HYBRID-GAZING SMOOTHING: Kalman Filter + EMA
    // Step 1: Kalman Filter (predictive smoothing with velocity estimation)
    _kalmanFilter.predict(); // Predict next position based on velocity
    _kalmanFilter.update(
      boundedGazeX,
      boundedGazeY,
    ); // Update with BOUNDED measurement
    final kalmanPos = _kalmanFilter.position;

    // Step 2: EMA (Exponential Moving Average) on top of Kalman output
    _emaX = _emaAlpha * kalmanPos[0] + (1.0 - _emaAlpha) * _emaX;
    _emaY = _emaAlpha * kalmanPos[1] + (1.0 - _emaAlpha) * _emaY;

    // Clamp smoothed coordinates to ensure they stay in bounds (safety check)
    final gazeNormalizedX = _emaX.clamp(0.0, 1.0);
    final gazeNormalizedY = _emaY.clamp(0.0, 1.0);

    // Map to screen coordinates (already bounded, no need for _applySoftBounds)
    final gazeX = gazeNormalizedX * screenWidth;
    final gazeY = gazeNormalizedY * screenHeight;

    // Debug logging (only occasionally to avoid spam)
    if (DateTime.now().millisecond < 100) {
      print(
        '🎯 GAZE: iris(${(fineAdjustX * 100).toStringAsFixed(1)},${(fineAdjustY * 100).toStringAsFixed(1)}) → (${gazeX.toInt()},${gazeY.toInt()})',
      );
    }

    final gazePoint = GazePoint(
      x: gazeX,
      y: gazeY,
      timestamp: DateTime.now(),
      confidence: 0.9,
    );

    // Store as previous for bad frame fallback
    _previousGazePoint = gazePoint;

    return gazePoint;
  }

  /// Gets eye open probability for blink detection
  double? getEyeOpenProbability(FaceMesh mesh, bool isLeftEye) {
    try {
      final points = mesh.landmarks;
      if (points.isEmpty) return null;

      // Calculate Eye Aspect Ratio from landmarks
      if (isLeftEye) {
        final top = points[159];
        final bottom = points[145];
        final left = points[33];
        final right = points[133];

        final vertical = (top['y']! - bottom['y']!).abs();
        final horizontal = (right['x']! - left['x']!).abs();

        if (horizontal == 0) return null;
        final ear = vertical / horizontal;
        return (ear * 4).clamp(0.0, 1.0);
      } else {
        final top = points[386];
        final bottom = points[374];
        final left = points[362];
        final right = points[263];

        final vertical = (top['y']! - bottom['y']!).abs();
        final horizontal = (right['x']! - left['x']!).abs();

        if (horizontal == 0) return null;
        final ear = vertical / horizontal;
        return (ear * 4).clamp(0.0, 1.0);
      }
    } catch (e) {
      return null;
    }
  }

  /// Disposes of resources
  Future<void> dispose() async {
    if (_isDisposed) return;

    _isDisposed = true;

    try {
      await platform.invokeMethod('close');
    } catch (e) {
      print('Error closing MediaPipe: $e');
    }

    _gazeController.close();
    print('MediaPipe detector disposed');
  }
}

/// Represents a face mesh from MediaPipe with 478 landmarks
class FaceMesh {
  final List<Map<String, double>> landmarks;
  final int landmarkCount;

  FaceMesh({required this.landmarks, required this.landmarkCount});

  factory FaceMesh.fromMap(Map<String, dynamic> map) {
    final List<dynamic> landmarksList = map['landmarks'] as List<dynamic>;
    final landmarks = landmarksList.map((lm) {
      final Map<String, dynamic> landmarkMap = Map<String, dynamic>.from(
        lm as Map,
      );
      return {
        'x': (landmarkMap['x'] as num).toDouble(),
        'y': (landmarkMap['y'] as num).toDouble(),
        'z': (landmarkMap['z'] as num).toDouble(),
      };
    }).toList();

    return FaceMesh(
      landmarks: landmarks,
      landmarkCount: (map['landmarkCount'] as num).toInt(),
    );
  }
}
