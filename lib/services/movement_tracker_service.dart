import 'dart:async';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../models/gaze_point.dart';
import '../models/aac_config.dart'; // For MovementMethod enum

/// Service for movement tracking (eye or head tracking) using ML Kit Face Detection
class MovementTrackerService {
  late final FaceDetector _faceDetector;
  bool _isDisposed = false;

  final StreamController<GazePoint?> _gazeController =
      StreamController<GazePoint?>.broadcast();

  /// Whether the service has been initialized
  bool get isInitialized => !_isDisposed;

  /// Stream of gaze points
  Stream<GazePoint?> get gazeStream => _gazeController.stream;
  
  // Calibration parameters - tune these for better accuracy
  static const double _horizontalOffset = 0.0; // Shift cursor left (-) or right (+)
  static const double _verticalOffset = 0.0; // Shift cursor up (-) or down (+) (as fraction of screen)

  /// Creates a movement tracker service with ML Kit Face Detection
  MovementTrackerService() {
    // Configure face detector for performance and eye tracking
    final options = FaceDetectorOptions(
      enableClassification: true, // For eye open probability
      enableLandmarks: true, // For eye positions
      enableTracking: true, // For consistent face tracking
      performanceMode: FaceDetectorMode.fast, // Use fast mode for real-time detection
      minFaceSize: 0.1, // Detect smaller faces (10% of image)
    );

    _faceDetector = FaceDetector(options: options);
    print('ML Kit Face Detector initialized with fast mode');
  }

  /// Processes an input image and detects faces
  Future<List<Face>> detectFaces(InputImage inputImage) async {
    if (_isDisposed) return [];

    try {
      final faces = await _faceDetector.processImage(inputImage);
      // Debug logging
      if (faces.isEmpty) {
        // Don't log every time, just occasionally
        if (DateTime.now().second % 5 == 0) {
          print('ML Kit: No faces detected in frame');
        }
      } else {
        print('ML Kit: Detected ${faces.length} face(s)');
      }
      return faces;
    } catch (e) {
      print('ML Kit error: $e');
      return [];
    }
  }

  /// Calculates gaze point from a detected face
  /// [movementMethod] determines tracking mode: eye or head
  /// [sensitivity] controls how much movement affects cursor (0.5 to 5.0, default 2.0)
  GazePoint? calculateGazePoint(
    Face face, 
    int screenWidth, 
    int screenHeight, 
    {MovementMethod movementMethod = MovementMethod.eye, double sensitivity = 2.0}
  ) {
    // Get head pose (Euler angles in degrees)
    final headYaw = face.headEulerAngleY ?? 0; // Yaw (left-right): -90 to +90
    final headPitch = face.headEulerAngleX ?? 0; // Pitch (up-down): -90 to +90

    double baseX, baseY;
    
    if (movementMethod == MovementMethod.eye) {
      // EYE TRACKING MODE: Use eye position + head pose
      final leftEye = face.landmarks[FaceLandmarkType.leftEye];
      final rightEye = face.landmarks[FaceLandmarkType.rightEye];

      if (leftEye == null || rightEye == null) {
        return null;
      }

      // Calculate center point between eyes (in camera pixel coordinates)
      final eyeCenterX = (leftEye.position.x + rightEye.position.x) / 2;
      final eyeCenterY = (leftEye.position.y + rightEye.position.y) / 2;
      
      // Get camera dimensions from face bounding box (more reliable than hardcoding)
      final boundingBox = face.boundingBox;
      final cameraWidth = boundingBox.right + boundingBox.left + boundingBox.width;
      final cameraHeight = boundingBox.bottom + boundingBox.top + boundingBox.height;

      // Normalize eye center to 0-1 range (percentage of camera frame)
      baseX = eyeCenterX / cameraWidth;
      baseY = eyeCenterY / cameraHeight;
    } else {
      // HEAD TRACKING MODE: Use center of screen as base, movement only from head pose
      baseX = 0.5; // Center of screen
      baseY = 0.5; // Center of screen
    }

    // Convert head angles to movement offset (in normalized 0-1 space)
    // Front camera is mirrored, so we need to invert:
    // - Positive yaw (head turns right) → cursor should move right → need positive offset
    // - Positive pitch (head tilts down) → cursor should move down → need positive offset
    // But the coordinate system is inverted, so we negate both
    // Normalize angles to roughly -1 to +1 range (divide by 90)
    final headOffsetX = -(headYaw / 90.0) * sensitivity;
    final headOffsetY = -(headPitch / 90.0) * sensitivity;

    // Apply head pose offset to base position
    final gazeNormalizedX = baseX + headOffsetX + _horizontalOffset;
    final gazeNormalizedY = baseY + headOffsetY + _verticalOffset;

    // Map to screen coordinates and clamp to screen bounds
    final gazeX = (gazeNormalizedX * screenWidth).clamp(0.0, screenWidth.toDouble());
    final gazeY = (gazeNormalizedY * screenHeight).clamp(0.0, screenHeight.toDouble());

    // Debug logging (occasional)
    if (DateTime.now().millisecond < 100) {
      final modeSymbol = movementMethod == MovementMethod.eye ? '👁️' : '🧑';
      print('$modeSymbol ${movementMethod.name.toUpperCase()}: '
            'head(${headYaw.toStringAsFixed(1)}°,${headPitch.toStringAsFixed(1)}°) '
            '→ screen(${gazeX.toInt()},${gazeY.toInt()})');
    }

    // Calculate confidence based on eye open probability
    final leftEyeOpen = face.leftEyeOpenProbability ?? 0.5;
    final rightEyeOpen = face.rightEyeOpenProbability ?? 0.5;
    final avgEyeOpen = (leftEyeOpen + rightEyeOpen) / 2;
    final confidence = avgEyeOpen.clamp(0.0, 1.0);

    return GazePoint(
      x: gazeX,
      y: gazeY,
      timestamp: DateTime.now(),
      confidence: confidence,
    );
  }

  /// Processes a face and emits gaze point to stream
  void processFace(Face face, int screenWidth, int screenHeight) {
    if (_isDisposed) return;

    final gazePoint = calculateGazePoint(face, screenWidth, screenHeight);
    _gazeController.add(gazePoint);
  }

  /// Calculates the Eye Aspect Ratio (EAR) for blink detection
  /// Returns null if eye landmarks are not available
  double? calculateEyeAspectRatio(Face face, bool isLeftEye) {
    // For ML Kit Face Detection, we use the eye open probability
    // as a proxy for EAR since contour points aren't always available
    if (isLeftEye) {
      return face.leftEyeOpenProbability;
    } else {
      return face.rightEyeOpenProbability;
    }
  }

  /// Disposes of resources
  void dispose() {
    if (_isDisposed) return;

    _isDisposed = true;
    _faceDetector.close();
    _gazeController.close();
  }
}

