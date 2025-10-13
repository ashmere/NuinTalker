import 'dart:async';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../models/gaze_point.dart';

/// Service for eye tracking using ML Kit Face Detection
class EyeTrackerService {
  late final FaceDetector _faceDetector;
  bool _isDisposed = false;

  final StreamController<GazePoint?> _gazeController =
      StreamController<GazePoint?>.broadcast();

  /// Whether the service has been initialized
  bool get isInitialized => !_isDisposed;

  /// Stream of gaze points
  Stream<GazePoint?> get gazeStream => _gazeController.stream;

  /// Creates an eye tracker service with ML Kit Face Detection
  EyeTrackerService() {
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
  GazePoint? calculateGazePoint(Face face, int screenWidth, int screenHeight) {
    // Get eye landmarks
    final leftEye = face.landmarks[FaceLandmarkType.leftEye];
    final rightEye = face.landmarks[FaceLandmarkType.rightEye];

    if (leftEye == null || rightEye == null) {
      return null;
    }

    // Calculate center point between eyes
    final eyeCenterX = (leftEye.position.x + rightEye.position.x) / 2;
    final eyeCenterY = (leftEye.position.y + rightEye.position.y) / 2;

    // Get head pose (Euler angles)
    final headY = face.headEulerAngleY ?? 0; // Yaw (left-right)
    final headX = face.headEulerAngleX ?? 0; // Pitch (up-down)

    // Apply head pose offset to gaze calculation
    // The head pose gives us the direction the head is facing
    // Front camera is mirrored, so we need to invert X
    // Positive Y angle means looking left (in camera view), so invert
    // Positive X angle means looking down, so invert
    
    final gazeOffsetX = -headY * 50; // Inverted and much higher sensitivity for horizontal (left/right)
    final gazeOffsetY = -headX * 50; // Inverted and much higher sensitivity for vertical (up/down)

    // Calculate gaze point
    final gazeX = eyeCenterX + gazeOffsetX;
    final gazeY = eyeCenterY + gazeOffsetY;

    // Normalize to screen coordinates
    // Map camera coordinates to screen coordinates
    final normalizedX = (gazeX / screenWidth).clamp(0.0, 1.0) * screenWidth;
    final normalizedY = (gazeY / screenHeight).clamp(0.0, 1.0) * screenHeight;

    // Calculate confidence based on eye open probability
    final leftEyeOpen = face.leftEyeOpenProbability ?? 0.5;
    final rightEyeOpen = face.rightEyeOpenProbability ?? 0.5;
    final avgEyeOpen = (leftEyeOpen + rightEyeOpen) / 2;

    // Confidence is higher when both eyes are clearly open
    final confidence = avgEyeOpen.clamp(0.0, 1.0);

    return GazePoint(
      x: normalizedX,
      y: normalizedY,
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

