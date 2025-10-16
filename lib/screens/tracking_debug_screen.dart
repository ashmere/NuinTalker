import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/app_state.dart';

/// Debug screen to test tracking accuracy with 4 sequential targets
class TrackingDebugScreen extends StatefulWidget {
  const TrackingDebugScreen({super.key});

  @override
  State<TrackingDebugScreen> createState() => _TrackingDebugScreenState();
}

class _TrackingDebugScreenState extends State<TrackingDebugScreen> {
  int _currentTarget = -1; // -1 = not started, 0-3 = target index
  bool _isFlashing = false;
  Timer? _sequenceTimer;
  final List<Map<String, dynamic>> _logData = [];

  // Target positions (top-left, top-right, bottom-right, bottom-left)
  final List<Map<String, dynamic>> _targets = [
    {
      'position': Alignment.topLeft,
      'name': '1: Top-Left',
      'icon': Icons.looks_one,
    },
    {
      'position': Alignment.topRight,
      'name': '2: Top-Right',
      'icon': Icons.looks_two,
    },
    {
      'position': Alignment.bottomRight,
      'name': '3: Bottom-Right',
      'icon': Icons.looks_3,
    },
    {
      'position': Alignment.bottomLeft,
      'name': '4: Bottom-Left',
      'icon': Icons.looks_4,
    },
  ];

  @override
  void dispose() {
    _sequenceTimer?.cancel();
    super.dispose();
  }

  void _startSequence() {
    // Reset tracking to screen center before starting
    final appState = Provider.of<AppState>(context, listen: false);
    appState.resetTracking();

    setState(() {
      _currentTarget = 0;
      _logData.clear();
    });
    _flashTarget(0);
  }

  void _flashTarget(int index) {
    if (index >= _targets.length) {
      // Sequence complete
      setState(() {
        _currentTarget = -1;
      });
      _showResults();
      return;
    }

    setState(() {
      _currentTarget = index;
      _isFlashing = true;
    });

    // Flash for 500ms
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() {
          _isFlashing = false;
        });
      }
    });

    // Log gaze data during flash
    _logGazeData(index);

    // Wait 3 seconds before next target (user moves gaze)
    _sequenceTimer = Timer(const Duration(seconds: 3), () {
      _flashTarget(index + 1);
    });
  }

  void _logGazeData(int targetIndex) {
    final appState = Provider.of<AppState>(context, listen: false);
    final gazePoint = appState.currentGazePoint;
    final irisMeasurements = appState.getRecentIrisMeasurements();

    final targetData = {
      'target': targetIndex + 1,
      'targetName': _targets[targetIndex]['name'],
      'gazeX': gazePoint?.x.toInt() ?? 0,
      'gazeY': gazePoint?.y.toInt() ?? 0,
      'confidence': gazePoint?.confidence ?? 0.0,
      'timestamp': DateTime.now(),
      'irisMeasurements': List<Map<String, double>>.from(
        irisMeasurements,
      ), // Capture iris data
    };

    setState(() {
      _logData.add(targetData);
    });

    print(
      '📊 TARGET ${targetIndex + 1} (${_targets[targetIndex]['name']}): '
      'Gaze=(${targetData['gazeX']}, ${targetData['gazeY']}) '
      'Confidence=${(targetData['confidence'] as double).toStringAsFixed(2)}',
    );
  }

  Future<File> _saveLogToFile() async {
    final appState = Provider.of<AppState>(context, listen: false);
    final directory = await getApplicationDocumentsDirectory();
    final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-');
    final file = File('${directory.path}/tracking_log_$timestamp.txt');

    // Get screen dimensions
    final screenSize = MediaQuery.of(context).size;
    final screenWidth = screenSize.width.toInt();
    final screenHeight = screenSize.height.toInt();

    // Build log content
    final buffer = StringBuffer();
    buffer.writeln('=' * 60);
    buffer.writeln('NuinTalker Tracking Debug Log');
    buffer.writeln('Generated: ${DateTime.now()}');
    buffer.writeln('=' * 60);
    buffer.writeln();
    // Get calibration data
    final calibrationOffset = appState.getCalibrationOffset();
    final calibrationX = calibrationOffset['x'] ?? 0.0;
    final calibrationY = calibrationOffset['y'] ?? 0.0;
    final isCalibrated = calibrationX != 0.0 || calibrationY != 0.0;

    buffer.writeln('DEVICE INFO:');
    buffer.writeln('  Screen Size: ${screenWidth}x$screenHeight pixels');
    buffer.writeln('  Movement Method: ${appState.movementMethod.name}');
    buffer.writeln('  Selection Method: ${appState.selectionMethod.name}');
    buffer.writeln(
      '  Eye Tracking Sensitivity: ${appState.eyeTrackingSensitivity}',
    );
    buffer.writeln('  Camera Resolution: ${appState.cameraResolution.name}');
    buffer.writeln('  Frame Skip: ${appState.cameraFrameSkip}');
    buffer.writeln('  Dwell Time: ${appState.dwellTime}s');
    buffer.writeln();
    buffer.writeln('CALIBRATION STATUS:');
    buffer.writeln('  Calibrated: ${isCalibrated ? 'YES' : 'NO'}');
    if (isCalibrated) {
      buffer.writeln(
        '  Offset X: ${(calibrationX * 100).toStringAsFixed(2)}% (${(calibrationX * screenWidth).toInt()} pixels)',
      );
      buffer.writeln(
        '  Offset Y: ${(calibrationY * 100).toStringAsFixed(2)}% (${(calibrationY * screenHeight).toInt()} pixels)',
      );
    }
    buffer.writeln();
    buffer.writeln('TRACKING TEST RESULTS:');
    buffer.writeln('-' * 60);

    for (var data in _logData) {
      buffer.writeln();
      buffer.writeln('Target ${data['target']}: ${data['targetName']}');
      buffer.writeln('  Timestamp: ${data['timestamp']}');
      buffer.writeln('  Gaze X: ${data['gazeX']} pixels');
      buffer.writeln('  Gaze Y: ${data['gazeY']} pixels');
      buffer.writeln(
        '  Confidence: ${(data['confidence'] as double).toStringAsFixed(3)}',
      );

      // Include raw iris measurements if available
      final irisMeasurements =
          data['irisMeasurements'] as List<Map<String, double>>?;
      if (irisMeasurements != null && irisMeasurements.isNotEmpty) {
        buffer.writeln(
          '  Raw Iris Data (recent ${irisMeasurements.length} measurements):',
        );
        buffer.writeln('    [HYBRID TRACKING approach for handheld AAC]');
        buffer.writeln(
          '    [Head pose (1.5x) PRIMARY coarse + Iris delta (15x) FINE precision]',
        );
        buffer.writeln(
          '    [Smoothing: Responsive Kalman (PN:0.1, MN:2.0) → EMA (α=0.6)]',
        );
        buffer.writeln(
          '    [No calibration - delta tracking = relative movement only]',
        );
        for (int i = 0; i < irisMeasurements.length; i++) {
          final m = irisMeasurements[i];
          final currentW = m['currentEyeWidth']?.toStringAsFixed(4) ?? 'N/A';
          final currentH = m['currentEyeHeight']?.toStringAsFixed(4) ?? 'N/A';
          final headYaw = m['headYaw']?.toStringAsFixed(3) ?? 'N/A';
          final headPitch = m['headPitch']?.toStringAsFixed(3) ?? 'N/A';
          buffer.writeln(
            '    [$i] Iris=(${m['rightIrisPosX']?.toStringAsFixed(3) ?? 'N/A'}, ${m['rightIrisPosY']?.toStringAsFixed(3) ?? 'N/A'}) '
            'AvgEye=(${m['eyeWidth']?.toStringAsFixed(4) ?? 'N/A'} x ${m['eyeHeight']?.toStringAsFixed(4) ?? 'N/A'}) '
            'CurrEye=($currentW x $currentH) '
            'Head=(yaw:$headYaw, pitch:$headPitch)',
          );
        }

        // Calculate statistics
        final avgIrisX =
            irisMeasurements
                .map((m) => m['rightIrisPosX'] ?? 0)
                .reduce((a, b) => a + b) /
            irisMeasurements.length;
        final avgIrisY =
            irisMeasurements
                .map((m) => m['rightIrisPosY'] ?? 0)
                .reduce((a, b) => a + b) /
            irisMeasurements.length;
        final avgEyeWidth =
            irisMeasurements
                .map((m) => m['eyeWidth'] ?? 0)
                .reduce((a, b) => a + b) /
            irisMeasurements.length;
        final avgEyeHeight =
            irisMeasurements
                .map((m) => m['eyeHeight'] ?? 0)
                .reduce((a, b) => a + b) /
            irisMeasurements.length;

        // Calculate range of iris movement
        final minIrisX = irisMeasurements
            .map((m) => m['rightIrisPosX'] ?? 0)
            .reduce((a, b) => a < b ? a : b);
        final maxIrisX = irisMeasurements
            .map((m) => m['rightIrisPosX'] ?? 0)
            .reduce((a, b) => a > b ? a : b);
        final minIrisY = irisMeasurements
            .map((m) => m['rightIrisPosY'] ?? 0)
            .reduce((a, b) => a < b ? a : b);
        final maxIrisY = irisMeasurements
            .map((m) => m['rightIrisPosY'] ?? 0)
            .reduce((a, b) => a > b ? a : b);

        buffer.writeln('  Iris Statistics (relative to stable corners):');
        buffer.writeln(
          '    Average Iris: X=${avgIrisX.toStringAsFixed(3)}, Y=${avgIrisY.toStringAsFixed(3)}',
        );
        buffer.writeln(
          '    Iris Range: X=${minIrisX.toStringAsFixed(3)}-${maxIrisX.toStringAsFixed(3)} (${(maxIrisX - minIrisX).toStringAsFixed(3)}), '
          'Y=${minIrisY.toStringAsFixed(3)}-${maxIrisY.toStringAsFixed(3)} (${(maxIrisY - minIrisY).toStringAsFixed(3)})',
        );
        buffer.writeln(
          '    Eye Size (for bad frame filtering): ${avgEyeWidth.toStringAsFixed(4)} x ${avgEyeHeight.toStringAsFixed(4)}',
        );

        // Calculate head pose statistics
        final avgHeadYaw =
            irisMeasurements
                .map((m) => m['headYaw'] ?? 0)
                .reduce((a, b) => a + b) /
            irisMeasurements.length;
        final avgHeadPitch =
            irisMeasurements
                .map((m) => m['headPitch'] ?? 0)
                .reduce((a, b) => a + b) /
            irisMeasurements.length;
        final minHeadYaw = irisMeasurements
            .map((m) => m['headYaw'] ?? 0)
            .reduce((a, b) => a < b ? a : b);
        final maxHeadYaw = irisMeasurements
            .map((m) => m['headYaw'] ?? 0)
            .reduce((a, b) => a > b ? a : b);
        final minHeadPitch = irisMeasurements
            .map((m) => m['headPitch'] ?? 0)
            .reduce((a, b) => a < b ? a : b);
        final maxHeadPitch = irisMeasurements
            .map((m) => m['headPitch'] ?? 0)
            .reduce((a, b) => a > b ? a : b);

        buffer.writeln('  Head Pose Statistics:');
        buffer.writeln(
          '    Average Head: Yaw=${avgHeadYaw.toStringAsFixed(3)}, Pitch=${avgHeadPitch.toStringAsFixed(3)}',
        );
        buffer.writeln(
          '    Head Range: Yaw=${minHeadYaw.toStringAsFixed(3)}-${maxHeadYaw.toStringAsFixed(3)} (${(maxHeadYaw - minHeadYaw).toStringAsFixed(3)}), '
          'Pitch=${minHeadPitch.toStringAsFixed(3)}-${maxHeadPitch.toStringAsFixed(3)} (${(maxHeadPitch - minHeadPitch).toStringAsFixed(3)})',
        );

        buffer.writeln(
          '    [Kalman Filter (predict+update) → EMA smoothing → screen mapping]',
        );
      }
    }

    buffer.writeln();
    buffer.writeln('=' * 60);
    buffer.writeln('ANALYSIS:');
    buffer.writeln('  Expected Target Positions:');
    buffer.writeln('    1. Top-Left:     (~100, ~100)');
    buffer.writeln('    2. Top-Right:    (~${screenWidth - 100}, ~100)');
    buffer.writeln(
      '    3. Bottom-Right: (~${screenWidth - 100}, ~${screenHeight - 100})',
    );
    buffer.writeln('    4. Bottom-Left:  (~100, ~${screenHeight - 100})');
    buffer.writeln();
    buffer.writeln('  Actual Gaze Positions:');
    for (var data in _logData) {
      buffer.writeln(
        '    ${data['target']}. ${data['targetName']}: (${data['gazeX']}, ${data['gazeY']})',
      );
    }
    buffer.writeln('=' * 60);

    await file.writeAsString(buffer.toString());
    return file;
  }

  void _showResults() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tracking Test Results'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Gaze positions when each target flashed:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ..._logData.map(
                (data) => Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Text(
                    '${data['targetName']}\n'
                    '  Gaze: (${data['gazeX']}, ${data['gazeY']})\n'
                    '  Confidence: ${(data['confidence'] as double).toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () async {
              try {
                final file = await _saveLogToFile();
                await Share.shareXFiles(
                  [XFile(file.path)],
                  subject: 'NuinTalker Tracking Debug Log',
                  text: 'Tracking test results from NuinTalker debug screen',
                );
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error sharing log: $e')),
                  );
                }
              }
            },
            child: const Text('📤 Share Log'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _startSequence(); // Run again
            },
            child: const Text('Run Again'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tracking Debug'),
        backgroundColor: Colors.teal,
      ),
      body: Stack(
        children: [
          // Instructions
          if (_currentTarget == -1)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.track_changes,
                      size: 80,
                      color: Colors.teal,
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Tracking Accuracy Test',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'This test will flash 4 targets in sequence:\n'
                      '1. Top-Left\n'
                      '2. Top-Right\n'
                      '3. Bottom-Right\n'
                      '4. Bottom-Left\n\n'
                      'Move your gaze to each target as it flashes.\n'
                      'Hold your head still and only move your eyes.',
                      style: TextStyle(fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton.icon(
                      onPressed: _startSequence,
                      icon: const Icon(Icons.play_arrow, size: 32),
                      label: const Text(
                        'START TEST',
                        style: TextStyle(fontSize: 20),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 48,
                          vertical: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Target markers
          ..._targets.asMap().entries.map((entry) {
            final index = entry.key;
            final target = entry.value;
            final isActive = _currentTarget == index;
            final isFlashing = isActive && _isFlashing;

            return Align(
              alignment: target['position'],
              child: Padding(
                padding: const EdgeInsets.all(40.0),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: isFlashing
                        ? Colors.yellow
                        : isActive
                        ? Colors.teal.shade300
                        : Colors.grey.shade300,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isActive ? Colors.teal : Colors.grey,
                      width: 4,
                    ),
                    boxShadow: isFlashing
                        ? [
                            BoxShadow(
                              color: Colors.yellow.withOpacity(0.8),
                              blurRadius: 20,
                              spreadRadius: 10,
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    target['icon'],
                    size: 50,
                    color: isActive ? Colors.white : Colors.grey.shade600,
                  ),
                ),
              ),
            );
          }),

          // Progress indicator (moved to top center to avoid overlapping targets)
          if (_currentTarget >= 0)
            Positioned(
              top: 32,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.8),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Target ${_currentTarget + 1} of ${_targets.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _targets[_currentTarget]['name'],
                        style: const TextStyle(
                          color: Colors.teal,
                          fontSize: 16,
                        ),
                      ),
                      if (_isFlashing)
                        const Padding(
                          padding: EdgeInsets.only(top: 8.0),
                          child: Text(
                            '📸 LOGGING...',
                            style: TextStyle(
                              color: Colors.yellow,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
