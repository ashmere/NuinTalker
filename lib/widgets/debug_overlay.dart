import 'package:flutter/material.dart';
import '../models/gaze_point.dart';

/// Debug overlay to visualize eye tracking status and gaze point
class DebugOverlay extends StatelessWidget {
  final GazePoint? gazePoint;
  final bool faceDetected;
  final bool blinkDetected;
  final Size screenSize;

  const DebugOverlay({
    super.key,
    required this.gazePoint,
    required this.faceDetected,
    required this.blinkDetected,
    required this.screenSize,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          // Status indicators in top-right corner
          Positioned(
            top: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Face detection status
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        faceDetected ? Icons.face : Icons.face_retouching_natural,
                        color: faceDetected ? Colors.green : Colors.red,
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        faceDetected ? 'Face Detected' : 'No Face',
                        style: TextStyle(
                          color: faceDetected ? Colors.green : Colors.red,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  
                  // Blink detection indicator
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.remove_red_eye,
                        color: blinkDetected ? Colors.yellow : Colors.grey,
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        blinkDetected ? 'BLINK!' : 'Watching',
                        style: TextStyle(
                          color: blinkDetected ? Colors.yellow : Colors.grey,
                          fontSize: 12,
                          fontWeight: blinkDetected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  
                  // Gaze coordinates
                  if (gazePoint != null)
                    Text(
                      'X: ${gazePoint!.x.toStringAsFixed(0)} Y: ${gazePoint!.y.toStringAsFixed(0)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontFamily: 'monospace',
                      ),
                    ),
                  
                  // Confidence
                  if (gazePoint != null)
                    Text(
                      'Conf: ${(gazePoint!.confidence * 100).toStringAsFixed(0)}%',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontFamily: 'monospace',
                      ),
                    ),
                ],
              ),
            ),
          ),
          
          // Gaze point crosshair
          if (gazePoint != null && faceDetected)
            Positioned(
              left: gazePoint!.x - 25,
              top: gazePoint!.y - 25,
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: blinkDetected ? Colors.red : Colors.cyan,
                    width: 2,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: blinkDetected ? Colors.red : Colors.cyan,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
          
          // Camera feed status at bottom
          Positioned(
            bottom: 120,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  faceDetected
                      ? '👀 Look at a word and blink to select it'
                      : '📷 Position your face in front of the camera',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

