/// Represents a single AAC item (word, phrase, or category)
class AACItem {
  final String id;
  final String text;
  final AACItemType type;
  final String? icon;
  final List<AACItem> children;

  const AACItem({
    required this.id,
    required this.text,
    required this.type,
    this.icon,
    this.children = const [],
  });

  /// Creates an AACItem from a map (for YAML parsing)
  factory AACItem.fromMap(Map<dynamic, dynamic> map) {
    final typeStr = map['type']?.toString() ?? 'word';
    final type = AACItemType.values.firstWhere(
      (t) => t.name == typeStr,
      orElse: () => AACItemType.word,
    );

    final childrenData = map['children'] as List<dynamic>?;
    final children = childrenData
            ?.map((child) => AACItem.fromMap(child as Map<dynamic, dynamic>))
            .toList() ??
        [];

    return AACItem(
      id: map['id']?.toString() ?? '',
      text: map['text']?.toString() ?? '',
      type: type,
      icon: map['icon']?.toString(),
      children: children,
    );
  }

  /// Converts this item to a map (for serialization)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': text,
      'type': type.name,
      if (icon != null) 'icon': icon,
      if (children.isNotEmpty)
        'children': children.map((c) => c.toMap()).toList(),
    };
  }

  /// Creates a copy with optional field updates
  AACItem copyWith({
    String? id,
    String? text,
    AACItemType? type,
    String? icon,
    List<AACItem>? children,
  }) {
    return AACItem(
      id: id ?? this.id,
      text: text ?? this.text,
      type: type ?? this.type,
      icon: icon ?? this.icon,
      children: children ?? this.children,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is AACItem &&
        other.id == id &&
        other.text == text &&
        other.type == type &&
        other.icon == icon;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        text.hashCode ^
        type.hashCode ^
        icon.hashCode;
  }

  @override
  String toString() {
    return 'AACItem(id: $id, text: $text, type: $type, icon: $icon, children: ${children.length})';
  }
}

/// Type of AAC item
enum AACItemType {
  word,
  phrase,
  category,
  back, // Navigation back to main screen
}

