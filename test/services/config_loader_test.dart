import 'package:flutter_test/flutter_test.dart';
import 'package:nuintalker/models/aac_config.dart';
import 'package:nuintalker/models/aac_item.dart';
import 'package:nuintalker/services/config_loader.dart';

void main() {
  group('ConfigLoader', () {
    late ConfigLoader configLoader;

    setUp(() {
      configLoader = ConfigLoader();
    });

    group('parseYaml', () {
      test('should parse simple grid configuration', () {
        // Arrange
        const yamlContent = '''
version: "1.0"
layout: "grid"
columns: 3
items:
  - id: "yes"
    text: "Yes"
    type: "word"
  - id: "no"
    text: "No"
    type: "word"
''';

        // Act
        final config = configLoader.parseYaml(yamlContent);

        // Assert
        expect(config.version, equals('1.0'));
        expect(config.layout, equals(LayoutType.grid));
        expect(config.columns, equals(3));
        expect(config.items.length, equals(2));
        expect(config.items[0].id, equals('yes'));
        expect(config.items[0].text, equals('Yes'));
        expect(config.items[0].type, equals(AACItemType.word));
      });

      test('should parse hierarchical configuration with categories', () {
        // Arrange
        const yamlContent = '''
version: "1.0"
layout: "grid"
columns: 2
items:
  - id: "food"
    text: "Food"
    type: "category"
    icon: "🍎"
    children:
      - id: "water"
        text: "Water"
        type: "word"
      - id: "hungry"
        text: "I'm hungry"
        type: "phrase"
''';

        // Act
        final config = configLoader.parseYaml(yamlContent);

        // Assert
        expect(config.items.length, equals(1));
        expect(config.items[0].type, equals(AACItemType.category));
        expect(config.items[0].icon, equals('🍎'));
        expect(config.items[0].children.length, equals(2));
        expect(config.items[0].children[0].text, equals('Water'));
        expect(config.items[0].children[1].type, equals(AACItemType.phrase));
      });

      test('should handle optional rows field', () {
        // Arrange
        const yamlContent = '''
version: "1.0"
layout: "grid"
columns: 3
rows: 4
items:
  - id: "item1"
    text: "Item 1"
    type: "word"
''';

        // Act
        final config = configLoader.parseYaml(yamlContent);

        // Assert
        expect(config.rows, equals(4));
        expect(config.effectiveRows, equals(4));
      });

      test('should calculate effective rows when not specified', () {
        // Arrange
        const yamlContent = '''
version: "1.0"
layout: "grid"
columns: 3
items:
  - id: "item1"
    text: "Item 1"
    type: "word"
  - id: "item2"
    text: "Item 2"
    type: "word"
  - id: "item3"
    text: "Item 3"
    type: "word"
  - id: "item4"
    text: "Item 4"
    type: "word"
''';

        // Act
        final config = configLoader.parseYaml(yamlContent);

        // Assert
        expect(config.rows, isNull);
        expect(config.effectiveRows, equals(2)); // 4 items / 3 columns = 2 rows
      });

      test('should throw exception when YAML is invalid', () {
        // Arrange
        const yamlContent = '''
invalid: yaml: content:
  - this is not valid
''';

        // Act & Assert
        expect(
          () => configLoader.parseYaml(yamlContent),
          throwsA(isA<ConfigException>()),
        );
      });

      test('should use defaults when layout and columns are missing', () {
        // Arrange
        const yamlContent = '''
version: "1.0"
# Missing layout and columns
items: []
''';

        // Act
        final config = configLoader.parseYaml(yamlContent);

        // Assert - should use default values
        expect(config.layout, equals(LayoutType.grid));
        expect(config.columns, equals(3));
      });

      test('should use default values when optional fields are missing', () {
        // Arrange
        const yamlContent = '''
items:
  - id: "test"
    text: "Test"
''';

        // Act
        final config = configLoader.parseYaml(yamlContent);

        // Assert
        expect(config.version, equals('1.0')); // Default version
        expect(config.layout, equals(LayoutType.grid)); // Default layout
        expect(config.columns, equals(3)); // Default columns
      });
    });

    group('loadFromAsset', () {
      test('should return default config when asset file not found', () async {
        // Act
        final config = await configLoader.loadFromAsset('nonexistent.yaml');

        // Assert
        expect(config, isNotNull);
        expect(config.items.isNotEmpty, isTrue);
        // Should return a minimal default config
      });
    });

    group('getDefaultConfig', () {
      test('should return a valid default configuration', () {
        // Act
        final config = configLoader.getDefaultConfig();

        // Assert
        expect(config, isNotNull);
        expect(config.version, equals('1.0'));
        expect(config.layout, equals(LayoutType.grid));
        expect(config.columns, greaterThan(0));
        expect(config.items.isNotEmpty, isTrue);
      });

      test('should include common AAC words in default config', () {
        // Act
        final config = configLoader.getDefaultConfig();

        // Assert
        final itemTexts = config.items.map((item) => item.text).toList();
        expect(itemTexts, contains('Yes'));
        expect(itemTexts, contains('No'));
        expect(itemTexts, contains('Help'));
      });
    });

    group('validateConfig', () {
      test('should return true for valid configuration', () {
        // Arrange
        const config = AACConfig(
          version: '1.0',
          layout: LayoutType.grid,
          columns: 3,
          items: [],
        );

        // Act
        final isValid = configLoader.validateConfig(config);

        // Assert
        expect(isValid, isTrue);
      });

      test('should return false when columns is less than 1', () {
        // Arrange
        const config = AACConfig(
          version: '1.0',
          layout: LayoutType.grid,
          columns: 0,
          items: [],
        );

        // Act
        final isValid = configLoader.validateConfig(config);

        // Assert
        expect(isValid, isFalse);
      });

      test('should return false when items have duplicate IDs', () {
        // Arrange
        const config = AACConfig(
          version: '1.0',
          layout: LayoutType.grid,
          columns: 3,
          items: [
            AACItem(id: 'test', text: 'Test 1', type: AACItemType.word),
            AACItem(id: 'test', text: 'Test 2', type: AACItemType.word),
          ],
        );

        // Act
        final isValid = configLoader.validateConfig(config);

        // Assert
        expect(isValid, isFalse);
      });
    });
  });
}

