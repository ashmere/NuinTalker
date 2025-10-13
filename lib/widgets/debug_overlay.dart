import 'package:flutter/material.dart';
import '../models/gaze_point.dart';

/// Debug overlay to visualize eye tracking status and gaze point
class DebugOverlay extends StatelessWidget {
  final GazePoint? gazePoint;
  final bool faceDetected;
  final bool blinkDetected;
  final Size screenSize;
  final bool showGazeCursor;

  const DebugOverlay({
    super.key,
    required this.gazePoint,
    required this.faceDetected,
    required this.blinkDetected,
    required this.screenSize,
    this.showGazeCursor = true,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          // Gaze point crosshair (only if enabled)
          if (showGazeCursor && gazePoint != null && faceDetected)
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
        ],
      ),
    );
  }
}

