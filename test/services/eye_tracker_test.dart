import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:nuintalker/models/gaze_point.dart';
import 'package:nuintalker/services/eye_tracker_service.dart';

void main() {
  group('EyeTrackerService', () {
    late EyeTrackerService eyeTracker;

    setUp(() {
      eyeTracker = EyeTrackerService();
    });

    tearDown(() {
      eyeTracker.dispose();
    });

    group('initialization', () {
      test('should create face detector with correct options', () {
        // Act & Assert
        expect(eyeTracker.isInitialized, isTrue);
      });
    });

    group('calculateGazePoint', () {
      test('should return null when face has no landmarks', () {
        // Arrange
        final face = Face(
          boundingBox: const FaceRectangle(left: 0, top: 0, right: 100, bottom: 100),
          landmarks: {},
          contours: {},
          headEulerAngleX: 0,
          headEulerAngleY: 0,
          headEulerAngleZ: 0,
          leftEyeOpenProbability: null,
          rightEyeOpenProbability: null,
          smilingProbability: null,
          trackingId: null,
        );

        // Act
        final gazePoint = eyeTracker.calculateGazePoint(face, 1920, 1080);

        // Assert
        expect(gazePoint, isNull);
      });

      test('should calculate gaze point from face landmarks', () {
        // Arrange
        final face = Face(
          boundingBox: const FaceRectangle(left: 400, top: 200, right: 600, bottom: 500),
          landmarks: {
            FaceLandmarkType.leftEye: FaceLandmark(
              type: FaceLandmarkType.leftEye,
              position: const FacePoint(x: 450, y: 300),
            ),
            FaceLandmarkType.rightEye: FaceLandmark(
              type: FaceLandmarkType.rightEye,
              position: const FacePoint(x: 550, y: 300),
            ),
          },
          contours: {},
          headEulerAngleX: 0,
          headEulerAngleY: 0,
          headEulerAngleZ: 0,
          leftEyeOpenProbability: 0.9,
          rightEyeOpenProbability: 0.9,
          smilingProbability: null,
          trackingId: null,
        );

        // Act
        final gazePoint = eyeTracker.calculateGazePoint(face, 1920, 1080);

        // Assert
        expect(gazePoint, isNotNull);
        expect(gazePoint!.x, greaterThan(0));
        expect(gazePoint.y, greaterThan(0));
        expect(gazePoint.confidence, greaterThan(0));
      });

      test('should include head pose in gaze calculation', () {
        // Arrange - face looking left
        final faceLeft = Face(
          boundingBox: const FaceRectangle(left: 400, top: 200, right: 600, bottom: 500),
          landmarks: {
            FaceLandmarkType.leftEye: FaceLandmark(
              type: FaceLandmarkType.leftEye,
              position: const FacePoint(x: 450, y: 300),
            ),
            FaceLandmarkType.rightEye: FaceLandmark(
              type: FaceLandmarkType.rightEye,
              position: const FacePoint(x: 550, y: 300),
            ),
          },
          contours: {},
          headEulerAngleX: 0,
          headEulerAngleY: -30, // Looking left
          headEulerAngleZ: 0,
          leftEyeOpenProbability: 0.9,
          rightEyeOpenProbability: 0.9,
          smilingProbability: null,
          trackingId: null,
        );

        // Arrange - face looking right
        final faceRight = Face(
          boundingBox: const FaceRectangle(left: 400, top: 200, right: 600, bottom: 500),
          landmarks: {
            FaceLandmarkType.leftEye: FaceLandmark(
              type: FaceLandmarkType.leftEye,
              position: const FacePoint(x: 450, y: 300),
            ),
            FaceLandmarkType.rightEye: FaceLandmark(
              type: FaceLandmarkType.rightEye,
              position: const FacePoint(x: 550, y: 300),
            ),
          },
          contours: {},
          headEulerAngleX: 0,
          headEulerAngleY: 30, // Looking right
          headEulerAngleZ: 0,
          leftEyeOpenProbability: 0.9,
          rightEyeOpenProbability: 0.9,
          smilingProbability: null,
          trackingId: null,
        );

        // Act
        final gazeLeft = eyeTracker.calculateGazePoint(faceLeft, 1920, 1080);
        final gazeRight = eyeTracker.calculateGazePoint(faceRight, 1920, 1080);

        // Assert
        expect(gazeLeft, isNotNull);
        expect(gazeRight, isNotNull);
        expect(gazeLeft!.x, lessThan(gazeRight!.x)); // Left gaze should be more left
      });
    });

    group('gazeStream', () {
      test('should provide stream of gaze points', () {
        // Act & Assert
        expect(eyeTracker.gazeStream, isA<Stream<GazePoint?>>());
      });
    });

    group('dispose', () {
      test('should clean up resources', () {
        // Act
        eyeTracker.dispose();

        // Assert - should not throw
        expect(() => eyeTracker.dispose(), returnsNormally);
      });
    });
  });
}

