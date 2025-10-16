import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import 'dart:math' as math;

/// Simple,toddler-friendly calibration screen
/// Shows a bright star in the center for the user to look at
class CalibrationScreen extends StatefulWidget {
  const CalibrationScreen({super.key});

  @override
  State<CalibrationScreen> createState() => _CalibrationScreenState();
}

class _CalibrationScreenState extends State<CalibrationScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  bool _isCalibrating = false;
  bool _isComplete = false;
  int _countdown = 3;
  
  // Multi-point calibration
  int _currentPointIndex = 0;
  final List<Map<String, double>> _calibrationPoints = [];
  final List<Offset> _targetPoints = []; // Will be set in initState

  @override
  void initState() {
    super.initState();
    // Pulse animation for the star
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    
    // Set up 5 calibration points (center first, then corners)
    // Using relative positions that will be converted to screen coordinates
    _targetPoints.addAll([
      const Offset(0.5, 0.5),   // Center (primary)
      const Offset(0.25, 0.25), // Top-left
      const Offset(0.75, 0.25), // Top-right
      const Offset(0.75, 0.75), // Bottom-right
      const Offset(0.25, 0.75), // Bottom-left
    ]);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _startCalibration() async {
    setState(() {
      _isCalibrating = true;
      _currentPointIndex = 0;
      _calibrationPoints.clear();
    });

    // Calibrate each point
    for (int i = 0; i < _targetPoints.length; i++) {
      if (!mounted) return;
      
      setState(() {
        _currentPointIndex = i;
        _countdown = 3;
      });

      // Countdown for this point
      for (int j = 3; j > 0; j--) {
        if (!mounted) return;
        setState(() => _countdown = j);
        await Future.delayed(const Duration(seconds: 1));
      }

      if (!mounted) return;

      // Capture calibration point
      final appState = context.read<AppState>();
      final currentGaze = appState.currentGazePoint;

      if (currentGaze != null) {
        final screenSize = MediaQuery.of(context).size;
        final targetX = _targetPoints[i].dx * screenSize.width;
        final targetY = _targetPoints[i].dy * screenSize.height;

        // Store the mapping: target -> actual gaze
        _calibrationPoints.add({
          'targetX': targetX,
          'targetY': targetY,
          'gazeX': currentGaze.x,
          'gazeY': currentGaze.y,
        });
        
        // Brief pause between points
        await Future.delayed(const Duration(milliseconds: 500));
      } else {
        // No gaze detected, show error
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Face not detected. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _isCalibrating = false;
          _calibrationPoints.clear();
        });
        return;
      }
    }

    // All points collected, calculate calibration
    _calculateCalibration();

    // Show success animation
    setState(() => _isComplete = true);

    await Future.delayed(const Duration(milliseconds: 1500));

    if (!mounted) return;
    Navigator.of(context).pop(true); // Return true to indicate success
  }

  void _calculateCalibration() {
    if (_calibrationPoints.length < 2) return;

    final appState = context.read<AppState>();
    final screenSize = MediaQuery.of(context).size;

    // Simple approach: Calculate average offset from all points
    double totalOffsetX = 0;
    double totalOffsetY = 0;

    for (final point in _calibrationPoints) {
      final offsetX = point['targetX']! - point['gazeX']!;
      final offsetY = point['targetY']! - point['gazeY']!;
      totalOffsetX += offsetX;
      totalOffsetY += offsetY;
    }

    // Average offset (normalized to 0-1 range)
    final avgOffsetX = (totalOffsetX / _calibrationPoints.length) / screenSize.width;
    final avgOffsetY = (totalOffsetY / _calibrationPoints.length) / screenSize.height;

    print('📍 Calibration: ${_calibrationPoints.length} points, offset=($avgOffsetX, $avgOffsetY)');

    // Apply calibration
    appState.setCalibrationOffset(avgOffsetX, avgOffsetY);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final appState = context.watch<AppState>();
    final isTracking = appState.currentGazePoint != null;

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E), // Dark blue background
      body: Stack(
        children: [
          // Background pattern (subtle dots)
          ...List.generate(20, (index) {
            final random = math.Random(index);
            return Positioned(
              left: size.width * random.nextDouble(),
              top: size.height * random.nextDouble(),
              child: Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
              ),
            );
          }),

          // Calibration target (positioned at current point)
          if (_targetPoints.isNotEmpty)
            Positioned(
              left: (size.width * _targetPoints[_currentPointIndex].dx) - 90,
              top: (size.height * _targetPoints[_currentPointIndex].dy) - 90,
              child: SizedBox(
                width: 180,
                height: 180,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Star/checkmark
                    AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, child) {
                        final scale = 1.0 + (_pulseController.value * 0.2);
                        return Transform.scale(
                          scale: scale,
                          child: Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  _isComplete
                                      ? Colors.green
                                      : Colors.yellow.shade300,
                                  _isComplete
                                      ? Colors.green.shade700
                                      : Colors.orange.shade400,
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: (_isComplete
                                          ? Colors.green
                                          : Colors.orange)
                                      .withOpacity(0.6),
                                  blurRadius: 40,
                                  spreadRadius: 10,
                                ),
                              ],
                            ),
                            child: Icon(
                              _isComplete ? Icons.check : Icons.star,
                              size: 70,
                              color: Colors.white,
                            ),
                          ),
                        );
                      },
                    ),
                    
                    // Countdown number OVERLAID on star
                    if (_isCalibrating && !_isComplete && _countdown > 0)
                      Text(
                        '$_countdown',
                        style: TextStyle(
                          fontSize: 80,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              color: Colors.black.withOpacity(0.5),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),

          // Main content (centered status/buttons)
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
                
                // Spacer where star would be (but star is now positioned)
                const SizedBox(height: 180),

                const SizedBox(height: 40),

                // Progress indicator
                if (_isCalibrating && !_isComplete)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.blue, width: 2),
                    ),
                    child: Text(
                      'Point ${_currentPointIndex + 1} of ${_targetPoints.length}',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  )
                else if (_isComplete)
                  const Text(
                    '✓ Calibration Complete!',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  )
                else
                  const SizedBox.shrink(),

                const SizedBox(height: 20),

                // Status text
                if (_isCalibrating && !_isComplete && _countdown == 0)
                  const Text(
                    'Looking...',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white70,
                    ),
                  )
                else if (_isComplete)
                  const Text(
                    '✓ Done!',
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  )
                else if (!_isCalibrating)
                  const Column(
                    children: [
                      Text(
                        'Calibrate Eye Tracking',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Follow the ⭐ to 5 different spots',
                        style: TextStyle(
                          fontSize: 20,
                          color: Colors.white70,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Keep looking until it turns green',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.white60,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),

                const Spacer(),

                // Face detection indicator
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color: isTracking
                        ? Colors.green.withOpacity(0.2)
                        : Colors.red.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: isTracking ? Colors.green : Colors.red,
                      width: 2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isTracking ? Icons.face : Icons.face_outlined,
                        color: isTracking ? Colors.green : Colors.red,
                        size: 24,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isTracking ? 'Face Detected' : 'No Face',
                        style: TextStyle(
                          color: isTracking ? Colors.green : Colors.red,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 40),

                // Action buttons
                if (!_isCalibrating)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Cancel button
                      ElevatedButton.icon(
                        onPressed: () => Navigator.of(context).pop(false),
                        icon: const Icon(Icons.close),
                        label: const Text('Cancel'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey.shade700,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 20,
                          ),
                          textStyle: const TextStyle(fontSize: 20),
                        ),
                      ),

                      const SizedBox(width: 20),

                      // Start/Tap button
                      ElevatedButton.icon(
                        onPressed: isTracking ? _startCalibration : null,
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Start'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.grey.shade600,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 48,
                            vertical: 20,
                          ),
                          textStyle: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                const SizedBox(height: 20),

                // Helper text
                if (!_isCalibrating)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 40),
                    child: Text(
                      'A caregiver can also tap "Start" when you\'re looking at the star',
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

