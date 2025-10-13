import 'package:flutter/material.dart';
import '../models/aac_item.dart';
import '../models/gaze_point.dart';
import '../models/aac_config.dart';

/// Widget that displays selected words/phrases and allows speaking them as a sentence
class SentenceBuilder extends StatelessWidget {
  final List<AACItem> selectedItems;
  final VoidCallback onClear;
  final VoidCallback onSpeak;
  final GazePoint? currentGazePoint;
  final SelectionMethod selectionMethod;

  const SentenceBuilder({
    super.key,
    required this.selectedItems,
    required this.onClear,
    required this.onSpeak,
    this.currentGazePoint,
    this.selectionMethod = SelectionMethod.blink,
  });

  @override
  Widget build(BuildContext context) {
    // Simple sentence display without buttons
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: selectedItems.isEmpty
          ? Center(
              child: Text(
                selectionMethod == SelectionMethod.blink 
                  ? 'Blink to select words'
                  : selectionMethod == SelectionMethod.mouth
                    ? 'Open mouth to select words'
                    : 'Dwell on words to select',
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

