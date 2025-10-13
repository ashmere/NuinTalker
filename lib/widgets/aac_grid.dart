import 'package:flutter/material.dart';
import '../models/aac_item.dart';
import '../models/gaze_point.dart';

/// Widget that displays AAC items in a grid layout
class AACGrid extends StatefulWidget {
  final List<AACItem> items;
  final int columns;
  final GazePoint? currentGazePoint;
  final Function(AACItem) onItemSelected;
  final Duration dwellTime;

  const AACGrid({
    super.key,
    required this.items,
    required this.columns,
    this.currentGazePoint,
    required this.onItemSelected,
    this.dwellTime = const Duration(milliseconds: 500),
  });

  @override
  State<AACGrid> createState() => _AACGridState();
}

class _AACGridState extends State<AACGrid> {
  String? _hoveredItemId;
  DateTime? _hoverStartTime;

  @override
  void didUpdateWidget(AACGrid oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Check if gaze point has changed
    if (widget.currentGazePoint != oldWidget.currentGazePoint) {
      _checkGazeOnItems();
    }
  }

  /// Checks which item (if any) the user is gazing at
  void _checkGazeOnItems() {
    if (widget.currentGazePoint == null) {
      setState(() {
        _hoveredItemId = null;
        _hoverStartTime = null;
      });
      return;
    }

    final gazePoint = widget.currentGazePoint!;
    
    // Find which item is being gazed at
    // This would need the actual positions of rendered items
    // For now, we'll use a simplified approach based on grid layout
    
    // In a real implementation, you'd calculate item bounds from RenderBox
    // and check if gaze point is within those bounds
  }

  @override
  Widget build(BuildContext context) {
    final rows = (widget.items.length / widget.columns).ceil();

    return GridView.builder(
      padding: const EdgeInsets.all(16.0),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: widget.columns,
        crossAxisSpacing: 12.0,
        mainAxisSpacing: 12.0,
        childAspectRatio: 1.2,
      ),
      itemCount: widget.items.length,
      itemBuilder: (context, index) {
        final item = widget.items[index];
        final isHovered = _hoveredItemId == item.id;

        return AACGridItem(
          item: item,
          isHighlighted: isHovered,
          onTap: () => widget.onItemSelected(item),
        );
      },
    );
  }
}

/// Individual AAC grid item
class AACGridItem extends StatelessWidget {
  final AACItem item;
  final bool isHighlighted;
  final VoidCallback onTap;

  const AACGridItem({
    super.key,
    required this.item,
    required this.isHighlighted,
    required this.onTap,
  });

  Color _getItemColor() {
    switch (item.type) {
      case AACItemType.word:
        return Colors.blue.shade100;
      case AACItemType.phrase:
        return Colors.green.shade100;
      case AACItemType.category:
        return Colors.orange.shade100;
    }
  }

  Color _getBorderColor() {
    switch (item.type) {
      case AACItemType.word:
        return Colors.blue.shade700;
      case AACItemType.phrase:
        return Colors.green.shade700;
      case AACItemType.category:
        return Colors.orange.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: isHighlighted ? _getBorderColor() : _getItemColor(),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _getBorderColor(),
            width: isHighlighted ? 4 : 2,
          ),
          boxShadow: isHighlighted
              ? [
                  BoxShadow(
                    color: _getBorderColor().withValues(alpha: 0.5),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ]
              : [],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (item.icon != null)
              Text(
                item.icon!,
                style: const TextStyle(fontSize: 32),
              ),
            if (item.icon != null) const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Text(
                item.text,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: isHighlighted ? Colors.white : Colors.black87,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

