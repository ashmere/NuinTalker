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
      padding: const EdgeInsets.all(8.0),
      decoration: const BoxDecoration(
        color: Colors.white,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Selected items display - compact
          Expanded(
            child: Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: selectedItems.isEmpty
                  ? Center(
                      child: Text(
                        'Blink to select words',
                        style: TextStyle(
                          fontSize: 13,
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
                              const SizedBox(width: 6),
                          ],
                        ],
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 8),
          
          // Action buttons - compact horizontal layout
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Speak button
              ElevatedButton.icon(
                onPressed: selectedItems.isEmpty ? null : onSpeak,
                icon: const Icon(Icons.volume_up, size: 20),
                label: const Text(
                  'Speak',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade600,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  minimumSize: const Size(90, 48),
                ),
              ),
              const SizedBox(width: 6),
              
              // Clear button
              ElevatedButton.icon(
                onPressed: selectedItems.isEmpty ? null : onClear,
                icon: const Icon(Icons.clear, size: 18),
                label: const Text(
                  'Clear',
                  style: TextStyle(fontSize: 13),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade50,
                  foregroundColor: Colors.red.shade700,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                    side: BorderSide(color: Colors.red.shade300),
                  ),
                  minimumSize: const Size(80, 48),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.blue.shade100,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue.shade300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Text(icon!, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 3),
          ],
          Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}

