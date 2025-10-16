import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import 'calibration_screen.dart';
import 'tracking_debug_screen.dart';

/// Settings screen for configuring grid layout and display options
class SettingsScreen extends StatefulWidget {
  final int currentColumns;
  final int currentRows;
  final bool showCameraPreview;
  final bool showGazeCursor;
  final bool showStatusIndicator;
  final double eyeTrackingSensitivity;
  final ResolutionPreset cameraResolution;
  final int cameraFrameSkip;
  final double dwellTime;
  final Function(int columns, int rows, bool showCameraPreview, bool showGazeCursor, bool showStatusIndicator, double sensitivity, ResolutionPreset resolution, int frameSkip, double dwellTime) onSave;

  const SettingsScreen({
    super.key,
    required this.currentColumns,
    required this.currentRows,
    required this.showCameraPreview,
    required this.showGazeCursor,
    required this.showStatusIndicator,
    required this.eyeTrackingSensitivity,
    required this.cameraResolution,
    required this.cameraFrameSkip,
    required this.dwellTime,
    required this.onSave,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late int _columns;
  late int _rows;
  late bool _showCameraPreview;
  late bool _showGazeCursor;
  late bool _showStatusIndicator;
  late double _sensitivity;
  late ResolutionPreset _cameraResolution;
  late int _frameSkip;
  late double _dwellTime;

  @override
  void initState() {
    super.initState();
    _columns = widget.currentColumns;
    _rows = widget.currentRows;
    _showCameraPreview = widget.showCameraPreview;
    _showGazeCursor = widget.showGazeCursor;
    _showStatusIndicator = widget.showStatusIndicator;
    _sensitivity = widget.eyeTrackingSensitivity;
    _cameraResolution = widget.cameraResolution;
    _frameSkip = widget.cameraFrameSkip;
    _dwellTime = widget.dwellTime;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.blue,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            
            // Columns setting
            _buildNumberSelector(
              label: 'Columns',
              value: _columns,
              min: 2,
              max: 6,
              onChanged: (value) => setState(() => _columns = value),
            ),
            
            const SizedBox(height: 24),
            
            // Rows setting
            _buildNumberSelector(
              label: 'Rows',
              value: _rows,
              min: 2,
              max: 8,
              onChanged: (value) => setState(() => _rows = value),
            ),
            
            const SizedBox(height: 16),
            
            // Preview info
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$_columns × $_rows',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade700,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '(${_columns * _rows} cards)',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Display options section
            Text(
              'Display Options',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.blue.shade900,
              ),
            ),
            const SizedBox(height: 12),
            
            // Camera preview toggle
            _buildToggleOption(
              label: 'Show Camera Preview',
              description: 'Display live camera feed for debugging',
              value: _showCameraPreview,
              onChanged: (value) => setState(() => _showCameraPreview = value),
              icon: Icons.camera_alt,
            ),
            
            const SizedBox(height: 12),
            
            // Gaze cursor toggle
            _buildToggleOption(
              label: 'Show Gaze Cursor',
              description: 'Display cursor ring showing where you\'re looking',
              value: _showGazeCursor,
              onChanged: (value) => setState(() => _showGazeCursor = value),
              icon: Icons.visibility,
            ),
            
            const SizedBox(height: 12),
            
            // Status indicator toggle
            _buildToggleOption(
              label: 'Show Status Indicator',
              description: 'Display "No face" / "Ready" status card',
              value: _showStatusIndicator,
              onChanged: (value) => setState(() => _showStatusIndicator = value),
              icon: Icons.info_outline,
            ),
            
            const SizedBox(height: 24),
            
            // Eye tracking sensitivity section
            Text(
              'Eye Tracking Sensitivity',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.blue.shade900,
              ),
            ),
            const SizedBox(height: 16),
            
            // Sensitivity slider
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Sensitivity:',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _sensitivity.toStringAsFixed(2),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Slider(
                    value: _sensitivity,
                    min: 0.5,
                    max: 5.0,
                    divisions: 18, // (5.0 - 0.5) / 0.25 = 18 divisions
                    label: _sensitivity.toStringAsFixed(2),
                    onChanged: (value) => setState(() => _sensitivity = value),
                    activeColor: Colors.blue,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Less (0.5)',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      Text(
                        'More (5.0)',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Adjust how much cursor moves with eye/head movement',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Dwell selection time section
            Text(
              'Dwell Selection Time',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.blue.shade900,
              ),
            ),
            const SizedBox(height: 16),
            
            // Dwell time slider
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Dwell Time:',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${_dwellTime.toStringAsFixed(2)}s',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.orange.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Slider(
                    value: _dwellTime,
                    min: 0.25,
                    max: 5.0,
                    divisions: 19, // (5.0 - 0.25) / 0.25 = 19 divisions
                    label: '${_dwellTime.toStringAsFixed(2)}s',
                    onChanged: (value) => setState(() => _dwellTime = value),
                    activeColor: Colors.orange,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Fast (0.25s)',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      Text(
                        'Slow (5.0s)',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'How long to look at item before it selects (dwell mode only)',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Camera settings section
            Text(
              'Camera Settings',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.blue.shade900,
              ),
            ),
            const SizedBox(height: 12),
            
            // Camera resolution selector
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Resolution:',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButton<ResolutionPreset>(
                    value: _cameraResolution,
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(
                        value: ResolutionPreset.low,
                        child: Text('Low (320x240) - Best battery'),
                      ),
                      DropdownMenuItem(
                        value: ResolutionPreset.medium,
                        child: Text('Medium (720x480) - Balanced'),
                      ),
                      DropdownMenuItem(
                        value: ResolutionPreset.high,
                        child: Text('High (1280x720) - More accuracy'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _cameraResolution = value);
                      }
                    },
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Lower resolution saves battery and processes faster',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 12),
            
            // Frame skip/FPS selector
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Processing Rate:',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '~${(30 / _frameSkip).round()} FPS',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  DropdownButton<int>(
                    value: _frameSkip,
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(
                        value: 1,
                        child: Text('Every frame (~30 FPS) - Fastest'),
                      ),
                      DropdownMenuItem(
                        value: 2,
                        child: Text('Every 2nd frame (~15 FPS) - Balanced'),
                      ),
                      DropdownMenuItem(
                        value: 3,
                        child: Text('Every 3rd frame (~10 FPS) - Battery saver'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _frameSkip = value);
                      }
                    },
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Lower FPS saves battery. 15 FPS is still smooth for eye tracking',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Calibration buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      // Navigate to calibration screen
                      final result = await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => const CalibrationScreen(),
                        ),
                      );
                      
                      if (result == true && mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('✓ Calibration complete!'),
                            backgroundColor: Colors.green,
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.adjust, size: 24),
                    label: const Text('Calibrate'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      // Reset calibration via Provider
                      final appState = context.read<AppState>();
                      appState.resetCalibration();
                      
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('🔄 Calibration reset to default'),
                          backgroundColor: Colors.blue,
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    icon: const Icon(Icons.refresh, size: 24),
                    label: const Text('Reset'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Tracking debug button
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const TrackingDebugScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.track_changes, size: 24),
              label: const Text('🔍 Debug Tracking'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 20),
                textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Save button
            ElevatedButton(
              onPressed: () {
                widget.onSave(_columns, _rows, _showCameraPreview, _showGazeCursor, _showStatusIndicator, _sensitivity, _cameraResolution, _frameSkip, _dwellTime);
                Navigator.of(context).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 20),
                textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              child: const Text('Save Settings'),
            ),
            
            const SizedBox(height: 12),
            
            // Cancel button
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 20),
                textStyle: const TextStyle(fontSize: 18),
              ),
              child: const Text('Cancel'),
            ),
            
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildNumberSelector({
    required String label,
    required int value,
    required int min,
    required int max,
    required Function(int) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Minus button
            IconButton(
              onPressed: value > min ? () => onChanged(value - 1) : null,
              icon: const Icon(Icons.remove_circle),
              iconSize: 40,
              color: value > min ? Colors.blue : Colors.grey,
            ),
            
            const SizedBox(width: 16),
            
            // Current value
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: Colors.blue.shade100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue, width: 2),
              ),
              child: Center(
                child: Text(
                  value.toString(),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              ),
            ),
            
            const SizedBox(width: 16),
            
            // Plus button
            IconButton(
              onPressed: value < max ? () => onChanged(value + 1) : null,
              icon: const Icon(Icons.add_circle),
              iconSize: 40,
              color: value < max ? Colors.blue : Colors.grey,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Center(
          child: Text(
            'Range: $min - $max',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildToggleOption({
    required String label,
    required String description,
    required bool value,
    required Function(bool) onChanged,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 32,
            color: value ? Colors.blue : Colors.grey,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: Colors.blue,
          ),
        ],
      ),
    );
  }
}

