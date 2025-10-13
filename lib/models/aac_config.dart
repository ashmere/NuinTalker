import 'aac_item.dart';

/// Represents the AAC configuration loaded from YAML
class AACConfig {
  final String version;
  final LayoutType layout;
  final int columns;
  final int? rows;
  final List<AACItem> items;
  final bool showCameraPreview;
  final bool showGazeCursor;
  final SelectionMethod selectionMethod;
  final MovementMethod movementMethod;

  const AACConfig({
    required this.version,
    required this.layout,
    required this.columns,
    this.rows,
    required this.items,
    this.showCameraPreview = false,
    this.showGazeCursor = true,
    this.selectionMethod = SelectionMethod.blink,
    this.movementMethod = MovementMethod.eye,
  });

  /// Creates an AACConfig from a map (for YAML parsing)
  factory AACConfig.fromMap(Map<dynamic, dynamic> map) {
    final layoutStr = map['layout']?.toString() ?? 'grid';
    final layout = LayoutType.values.firstWhere(
      (l) => l.name == layoutStr,
      orElse: () => LayoutType.grid,
    );

    final itemsData = map['items'] as List<dynamic>?;
    final items = itemsData
            ?.map((item) => AACItem.fromMap(item as Map<dynamic, dynamic>))
            .toList() ??
        [];

    // Parse rows only if it exists in the map
    int? rows;
    if (map.containsKey('rows') && map['rows'] != null) {
      rows = int.tryParse(map['rows'].toString());
    }

    final selectionMethodStr = map['selection_method']?.toString() ?? 'blink';
    final selectionMethod = SelectionMethod.values.firstWhere(
      (s) => s.name == selectionMethodStr,
      orElse: () => SelectionMethod.blink,
    );

    final movementMethodStr = map['movement_method']?.toString() ?? 'eye';
    final movementMethod = MovementMethod.values.firstWhere(
      (m) => m.name == movementMethodStr,
      orElse: () => MovementMethod.eye,
    );

    return AACConfig(
      version: map['version']?.toString() ?? '1.0',
      layout: layout,
      columns: int.tryParse(map['columns']?.toString() ?? '3') ?? 3,
      rows: rows,
      items: items,
      showCameraPreview: map['show_camera_preview'] == true,
      showGazeCursor: map['show_gaze_cursor'] != false, // Default to true
      selectionMethod: selectionMethod,
      movementMethod: movementMethod,
    );
  }

  /// Converts this config to a map (for serialization)
  Map<String, dynamic> toMap() {
    return {
      'version': version,
      'layout': layout.name,
      'columns': columns,
      if (rows != null) 'rows': rows,
      'items': items.map((item) => item.toMap()).toList(),
      'show_camera_preview': showCameraPreview,
      'show_gaze_cursor': showGazeCursor,
      'selection_method': selectionMethod.name,
      'movement_method': movementMethod.name,
    };
  }

  /// Calculates the number of rows needed based on items and columns
  int get effectiveRows {
    if (rows != null && rows! > 0) return rows!;
    return (items.length / columns).ceil();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is AACConfig &&
        other.version == version &&
        other.layout == layout &&
        other.columns == columns &&
        other.rows == rows &&
        other.items.length == items.length &&
        other.showCameraPreview == showCameraPreview &&
        other.showGazeCursor == showGazeCursor &&
        other.selectionMethod == selectionMethod &&
        other.movementMethod == movementMethod;
  }

  @override
  int get hashCode {
    return version.hashCode ^
        layout.hashCode ^
        columns.hashCode ^
        rows.hashCode ^
        items.length.hashCode ^
        showCameraPreview.hashCode ^
        showGazeCursor.hashCode ^
        selectionMethod.hashCode ^
        movementMethod.hashCode;
  }

  @override
  String toString() {
    return 'AACConfig(version: $version, layout: $layout, columns: $columns, items: ${items.length})';
  }
}

/// Layout type for the AAC grid
enum LayoutType {
  grid,
  list,
}

/// Selection method for choosing AAC items
enum SelectionMethod {
  blink,  // User blinks to select
  mouth,  // User opens mouth to select
  dwell,  // User dwells (gazes) for a duration to select
}

/// Movement method for cursor tracking
enum MovementMethod {
  eye,   // Track eye gaze for cursor movement
  head,  // Track head pose for cursor movement
}

