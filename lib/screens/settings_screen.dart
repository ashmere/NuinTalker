import 'package:flutter/material.dart';

/// Settings screen for configuring grid layout
class SettingsScreen extends StatefulWidget {
  final int currentColumns;
  final int currentRows;
  final Function(int columns, int rows) onSave;

  const SettingsScreen({
    super.key,
    required this.currentColumns,
    required this.currentRows,
    required this.onSave,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late int _columns;
  late int _rows;

  @override
  void initState() {
    super.initState();
    _columns = widget.currentColumns;
    _rows = widget.currentRows;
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
            
            const Spacer(),
            
            // Save button
            ElevatedButton(
              onPressed: () {
                widget.onSave(_columns, _rows);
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
}

