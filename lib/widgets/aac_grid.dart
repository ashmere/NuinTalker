import 'dart:async';
import 'package:flutter/material.dart';
import '../models/aac_item.dart';
import '../models/gaze_point.dart';

/// Widget that displays AAC items in a grid layout
class AACGrid extends StatefulWidget {
  final List<AACItem> items;
  final int columns;
  final GazePoint? currentGazePoint;
  final Function(AACItem) onItemSelected;
  final Function(AACItem?)? onItemHovered;
  final Duration dwellTime;

  const AACGrid({
    super.key,
    required this.items,
    required this.columns,
    this.currentGazePoint,
    required this.onItemSelected,
    this.onItemHovered,
    this.dwellTime = const Duration(milliseconds: 500),
  });

  @override
  State<AACGrid> createState() => _AACGridState();
}

class _AACGridState extends State<AACGrid> {
  String? _hoveredItemId;
  DateTime? _hoverStartTime;
  String? _candidateItemId;
  DateTime? _candidateStartTime;
  final GlobalKey _gridKey = GlobalKey();
  static const Duration _minDwellTime = Duration(milliseconds: 250); // Faster hover detection to follow cursor better
  Timer? _progressTimer; // Timer for smooth progress animation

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
      if (_hoveredItemId != null) {
        _progressTimer?.cancel();
        _progressTimer = null;
        setState(() {
          _hoveredItemId = null;
          _hoverStartTime = null;
        });
        widget.onItemHovered?.call(null);
      }
      return;
    }

    final gazePoint = widget.currentGazePoint!;
    final context = _gridKey.currentContext;
    if (context == null) return;
    
    final RenderBox? box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    
    // Get grid size and position
    final gridSize = box.size;
    final gridOffset = box.localToGlobal(Offset.zero);
    
    // Calculate relative position within grid
    final relativeX = gazePoint.x - gridOffset.dx;
    final relativeY = gazePoint.y - gridOffset.dy;
    
    // Check if gaze is within grid bounds
    if (relativeX < 0 || relativeX > gridSize.width ||
        relativeY < 0 || relativeY > gridSize.height) {
      if (_hoveredItemId != null) {
        _progressTimer?.cancel();
        _progressTimer = null;
        setState(() {
          _hoveredItemId = null;
          _hoverStartTime = null;
        });
        widget.onItemHovered?.call(null);
      }
      return;
    }
    
    // Calculate which grid cell is being looked at
    // Account for padding and spacing
    const padding = 16.0;
    const spacing = 12.0;
    
    final availableWidth = gridSize.width - (2 * padding) - ((widget.columns - 1) * spacing);
    final cellWidth = availableWidth / widget.columns;
    
    final rows = (widget.items.length / widget.columns).ceil();
    final availableHeight = gridSize.height - (2 * padding) - ((rows - 1) * spacing);
    final cellHeight = availableHeight / rows;
    
    final adjustedX = relativeX - padding;
    final adjustedY = relativeY - padding;
    
    if (adjustedX < 0 || adjustedY < 0) {
      if (_hoveredItemId != null) {
        _progressTimer?.cancel();
        _progressTimer = null;
        setState(() {
          _hoveredItemId = null;
          _hoverStartTime = null;
        });
        widget.onItemHovered?.call(null);
      }
      return;
    }
    
    final col = (adjustedX / (cellWidth + spacing)).floor();
    final row = (adjustedY / (cellHeight + spacing)).floor();
    
    final index = row * widget.columns + col;
    
    if (index >= 0 && index < widget.items.length) {
      final item = widget.items[index];
      
      // If this is a new item being looked at
      if (_hoveredItemId != item.id) {
        // If this is the same candidate, check if dwell time has passed
        if (_candidateItemId == item.id && _candidateStartTime != null) {
          final dwellDuration = DateTime.now().difference(_candidateStartTime!);
          
          if (dwellDuration >= _minDwellTime) {
            // Dwell time met, commit the hover
            setState(() {
              _hoveredItemId = item.id;
              _hoverStartTime = DateTime.now();
              _candidateItemId = null;
              _candidateStartTime = null;
            });
            widget.onItemHovered?.call(item);
            
            // Start progress timer for smooth animation (60 FPS)
            _progressTimer?.cancel();
            _progressTimer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
              if (mounted) {
                setState(() {
                  // Just trigger rebuild to update progress
                });
              } else {
                timer.cancel();
              }
            });
          }
          // Otherwise, keep waiting for dwell time
        } else {
          // New candidate item
          setState(() {
            _candidateItemId = item.id;
            _candidateStartTime = DateTime.now();
          });
          
          // Schedule a check after dwell time
          Future.delayed(_minDwellTime, () {
            if (mounted && _candidateItemId == item.id) {
              _checkGazeOnItems();
            }
          });
        }
      }
    } else {
      // Looking away from grid or in spacing
      if (_hoveredItemId != null || _candidateItemId != null) {
        _progressTimer?.cancel();
        _progressTimer = null;
        setState(() {
          _hoveredItemId = null;
          _hoverStartTime = null;
          _candidateItemId = null;
          _candidateStartTime = null;
        });
        widget.onItemHovered?.call(null);
      }
    }
  }
  
  @override
  void dispose() {
    _progressTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rows = (widget.items.length / widget.columns).ceil();

    return LayoutBuilder(
      builder: (context, constraints) {
        // Calculate card dimensions based on available space
        const double padding = 16.0;
        const double spacing = 12.0;
        
        // Calculate uniform aspect ratio based on available space
        // This ensures all cards are exactly the same size
        final availableWidth = constraints.maxWidth - (padding * 2);
        final availableHeight = constraints.maxHeight - (padding * 2);
        
        final cardWidth = (availableWidth - (spacing * (widget.columns - 1))) / widget.columns;
        final cardHeight = (availableHeight - (spacing * (rows - 1))) / rows;
        
        // Use actual calculated aspect ratio (no clamping = uniform cards)
        final childAspectRatio = cardWidth / cardHeight;
        
        return GridView.builder(
          key: _gridKey,
          padding: const EdgeInsets.all(padding),
          physics: const NeverScrollableScrollPhysics(), // Disable scrolling
          shrinkWrap: true, // Use only the space needed
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: widget.columns,
            crossAxisSpacing: spacing,
            mainAxisSpacing: spacing,
            childAspectRatio: childAspectRatio,
          ),
      itemCount: widget.items.length,
      itemBuilder: (context, index) {
        final item = widget.items[index];
        final isHovered = _hoveredItemId == item.id;
        
        // Calculate dwell progress for this item (0.0 to 1.0)
        double? dwellProgress;
        if (isHovered && _hoverStartTime != null) {
          final elapsed = DateTime.now().difference(_hoverStartTime!);
          dwellProgress = (elapsed.inMilliseconds / widget.dwellTime.inMilliseconds).clamp(0.0, 1.0);
        }

        return AACGridItem(
          item: item,
          isHighlighted: isHovered,
          dwellProgress: dwellProgress,
          onTap: () => widget.onItemSelected(item),
        );
      },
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
  final double? dwellProgress; // 0.0 to 1.0, null if not dwelling

  const AACGridItem({
    super.key,
    required this.item,
    required this.isHighlighted,
    required this.onTap,
    this.dwellProgress,
  });

  Color _getItemColor() {
    switch (item.type) {
      case AACItemType.word:
        return Colors.blue.shade100;
      case AACItemType.phrase:
        return Colors.green.shade100;
      case AACItemType.category:
        return Colors.orange.shade100;
      case AACItemType.back:
        return Colors.purple.shade100;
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
      case AACItemType.back:
        return Colors.purple.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          AnimatedContainer(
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
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (item.icon != null)
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: Text(
                      item.icon!,
                      style: const TextStyle(fontSize: 40),
                    ),
                  ),
                ),
              if (item.icon != null) const SizedBox(height: 4),
              Flexible(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      item.text,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isHighlighted ? Colors.white : Colors.black87,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
          ),
          
          // Dwell progress indicator
          if (dwellProgress != null && dwellProgress! > 0.0)
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: CircularProgressIndicator(
                  value: dwellProgress,
                  strokeWidth: 6,
                  backgroundColor: Colors.white.withOpacity(0.3),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _getBorderColor(),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

