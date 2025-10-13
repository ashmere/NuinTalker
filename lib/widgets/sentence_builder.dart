import 'package:flutter/material.dart';
import '../models/aac_item.dart';
import '../models/gaze_point.dart';

/// Widget that displays selected words/phrases and allows speaking them as a sentence
class SentenceBuilder extends StatelessWidget {
  final List<AACItem> selectedItems;
  final VoidCallback onClear;
  final VoidCallback onSpeak;
  final GazePoint? currentGazePoint;

  const SentenceBuilder({
    super.key,
    required this.selectedItems,
    required this.onClear,
    required this.onSpeak,
    this.currentGazePoint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 120,
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Selected items display
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: selectedItems.isEmpty
                  ? Center(
                      child: Text(
                        'Select words by blinking at them',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    )
                  : SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (int i = 0; i < selectedItems.length; i++) ...[
                            _WordChip(
                              text: selectedItems[i].text,
                              icon: selectedItems[i].icon,
                            ),
                            if (i < selectedItems.length - 1)
                              const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 16),
          
          // Action buttons
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Speak button
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: selectedItems.isEmpty ? null : onSpeak,
                  icon: const Icon(Icons.volume_up, size: 28),
                  label: const Text(
                    'Speak',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              
              // Clear button
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: selectedItems.isEmpty ? null : onClear,
                  icon: const Icon(Icons.clear, size: 24),
                  label: const Text(
                    'Clear',
                    style: TextStyle(fontSize: 14),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red.shade600,
                    side: BorderSide(color: Colors.red.shade600),
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Individual word chip in the sentence builder
class _WordChip extends StatelessWidget {
  final String text;
  final String? icon;

  const _WordChip({
    required this.text,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.blue.shade100,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blue.shade300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Text(icon!, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}

