import 'package:flutter/services.dart';
import 'package:yaml/yaml.dart';
import '../models/aac_config.dart';
import '../models/aac_item.dart';

/// Service for loading and parsing AAC configuration from YAML files
class ConfigLoader {
  /// Parses YAML content into an AACConfig object
  AACConfig parseYaml(String yamlContent) {
    try {
      final dynamic doc = loadYaml(yamlContent);

      if (doc == null) {
        throw ConfigException('YAML content is empty or invalid');
      }

      if (doc is! Map) {
        throw ConfigException('YAML root must be a map');
      }

      final config = AACConfig.fromMap(doc);

      if (!validateConfig(config)) {
        throw ConfigException('Configuration validation failed');
      }

      return config;
    } on YamlException catch (e) {
      throw ConfigException('Invalid YAML format: ${e.message}');
    } catch (e) {
      if (e is ConfigException) rethrow;
      throw ConfigException('Error parsing configuration: $e');
    }
  }

  /// Loads configuration from an asset file
  Future<AACConfig> loadFromAsset(String assetPath) async {
    try {
      final yamlContent = await rootBundle.loadString(assetPath);
      return parseYaml(yamlContent);
    } catch (e) {
      // If asset not found or error loading, return default config
      return getDefaultConfig();
    }
  }

  /// Returns a default AAC configuration
  AACConfig getDefaultConfig() {
    return const AACConfig(
      version: '1.0',
      layout: LayoutType.grid,
      columns: 3,
      items: [
        AACItem(
          id: 'yes',
          text: 'Yes',
          type: AACItemType.word,
        ),
        AACItem(
          id: 'no',
          text: 'No',
          type: AACItemType.word,
        ),
        AACItem(
          id: 'help',
          text: 'Help',
          type: AACItemType.word,
        ),
        AACItem(
          id: 'stop',
          text: 'Stop',
          type: AACItemType.word,
        ),
        AACItem(
          id: 'please',
          text: 'Please',
          type: AACItemType.word,
        ),
        AACItem(
          id: 'thank_you',
          text: 'Thank you',
          type: AACItemType.phrase,
        ),
        AACItem(
          id: 'i_want',
          text: 'I want',
          type: AACItemType.phrase,
        ),
        AACItem(
          id: 'i_need',
          text: 'I need',
          type: AACItemType.phrase,
        ),
        AACItem(
          id: 'food',
          text: 'Food',
          type: AACItemType.category,
          icon: '🍎',
          children: [
            AACItem(
              id: 'water',
              text: 'Water',
              type: AACItemType.word,
            ),
            AACItem(
              id: 'hungry',
              text: "I'm hungry",
              type: AACItemType.phrase,
            ),
            AACItem(
              id: 'thirsty',
              text: "I'm thirsty",
              type: AACItemType.phrase,
            ),
          ],
        ),
      ],
    );
  }

  /// Validates an AAC configuration
  bool validateConfig(AACConfig config) {
    // Check columns is valid
    if (config.columns < 1) {
      return false;
    }

    // Check rows is valid if specified
    if (config.rows != null && config.rows! < 1) {
      return false;
    }

    // Check for duplicate IDs
    final ids = <String>{};
    if (!_checkDuplicateIds(config.items, ids)) {
      return false;
    }

    return true;
  }

  /// Recursively checks for duplicate IDs in items and their children
  bool _checkDuplicateIds(List<AACItem> items, Set<String> ids) {
    for (final item in items) {
      // Skip empty IDs
      if (item.id.isEmpty) continue;

      if (ids.contains(item.id)) {
        return false; // Duplicate ID found
      }
      ids.add(item.id);

      // Check children recursively
      if (item.children.isNotEmpty) {
        if (!_checkDuplicateIds(item.children, ids)) {
          return false;
        }
      }
    }
    return true;
  }
}

/// Exception thrown when configuration loading or parsing fails
class ConfigException implements Exception {
  final String message;

  ConfigException(this.message);

  @override
  String toString() => 'ConfigException: $message';
}

