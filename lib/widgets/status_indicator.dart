import 'package:flutter/material.dart';
import '../models/gaze_point.dart';

/// Compact status indicator widget showing face detection and blink status
class StatusIndicator extends StatelessWidget {
  final bool faceDetected;
  final bool blinkDetected;
  final GazePoint? gazePoint;

  const StatusIndicator({
    super.key,
    required this.faceDetected,
    required this.blinkDetected,
    this.gazePoint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: faceDetected ? Colors.green : Colors.red.withValues(alpha: 0.5),
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Face detection status
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                faceDetected ? Icons.face : Icons.face_retouching_natural,
                color: faceDetected ? Colors.green : Colors.red,
                size: 16,
              ),
              const SizedBox(width: 4),
              Text(
                faceDetected ? 'Tracking' : 'No Face',
                style: TextStyle(
                  color: faceDetected ? Colors.green : Colors.red,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          
          // Blink detection indicator
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.remove_red_eye,
                color: blinkDetected ? Colors.yellow : Colors.grey.shade600,
                size: 16,
              ),
              const SizedBox(width: 4),
              Text(
                blinkDetected ? 'BLINK!' : 'Ready',
                style: TextStyle(
                  color: blinkDetected ? Colors.yellow : Colors.grey.shade400,
                  fontSize: 11,
                  fontWeight: blinkDetected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

