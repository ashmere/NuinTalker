import 'package:flutter/material.dart';

/// Settings screen for configuring grid layout and display options
class SettingsScreen extends StatefulWidget {
  final int currentColumns;
  final int currentRows;
  final bool showCameraPreview;
  final bool showGazeCursor;
  final double eyeTrackingSensitivity;
  final Function(int columns, int rows, bool showCameraPreview, bool showGazeCursor, double sensitivity) onSave;

  const SettingsScreen({
    super.key,
    required this.currentColumns,
    required this.currentRows,
    required this.showCameraPreview,
    required this.showGazeCursor,
    required this.eyeTrackingSensitivity,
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
  late double _sensitivity;

  @override
  void initState() {
    super.initState();
    _columns = widget.currentColumns;
    _rows = widget.currentRows;
    _showCameraPreview = widget.showCameraPreview;
    _showGazeCursor = widget.showGazeCursor;
    _sensitivity = widget.eyeTrackingSensitivity;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Grid Settings'),
        backgroundColor: Colors.blue,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            
            // Columns setting
            _buildNumberSelector(
              label: 'Columns',
              value: _columns,
              min: 2,
              max: 6,
              onChanged: (value) => setState(() => _columns = value),
            ),
            
            const SizedBox(height: 40),
            
            // Rows setting
            _buildNumberSelector(
              label: 'Rows',
              value: _rows,
              min: 2,
              max: 8,
              onChanged: (value) => setState(() => _rows = value),
            ),
            
            const SizedBox(height: 40),
            
            // Preview info
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Column(
                children: [
                  Text(
                    'Grid Preview',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade900,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '$_columns columns × $_rows rows',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Total: ${_columns * _rows} cards per screen',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 40),
            
            // Display options section
            Text(
              'Display Options',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.blue.shade900,
              ),
            ),
            const SizedBox(height: 16),
            
            // Camera preview toggle
            _buildToggleOption(
              label: 'Show Camera Preview',
              description: 'Display live camera feed for debugging',
              value: _showCameraPreview,
              onChanged: (value) => setState(() => _showCameraPreview = value),
              icon: Icons.camera_alt,
            ),
            
            const SizedBox(height: 16),
            
            // Gaze cursor toggle
            _buildToggleOption(
              label: 'Show Gaze Cursor',
              description: 'Display cursor ring showing where you\'re looking',
              value: _showGazeCursor,
              onChanged: (value) => setState(() => _showGazeCursor = value),
              icon: Icons.visibility,
            ),
            
            const SizedBox(height: 40),
            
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
            
            const Spacer(),
            
            // Save button
            ElevatedButton(
              onPressed: () {
                widget.onSave(_columns, _rows, _showCameraPreview, _showGazeCursor, _sensitivity);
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
            
            const SizedBox(height: 20),
            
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
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Minus button
            IconButton(
              onPressed: value > min ? () => onChanged(value - 1) : null,
              icon: const Icon(Icons.remove_circle),
              iconSize: 48,
              color: value > min ? Colors.blue : Colors.grey,
            ),
            
            const SizedBox(width: 20),
            
            // Current value
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.blue.shade100,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue, width: 2),
              ),
              child: Center(
                child: Text(
                  value.toString(),
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              ),
            ),
            
            const SizedBox(width: 20),
            
            // Plus button
            IconButton(
              onPressed: value < max ? () => onChanged(value + 1) : null,
              icon: const Icon(Icons.add_circle),
              iconSize: 48,
              color: value < max ? Colors.blue : Colors.grey,
            ),
          ],
        ),
        const SizedBox(height: 8),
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

