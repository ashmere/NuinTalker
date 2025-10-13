import 'package:flutter_test/flutter_test.dart';
import 'package:nuintalker/services/tts_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  
  group('TTSService', () {
    late TTSService ttsService;

    setUp(() {
      ttsService = TTSService();
    });

    tearDown(() async {
      await ttsService.dispose();
    });

    group('initialization', () {
      test('should initialize successfully', () async {
        // Act
        await ttsService.initialize();

        // Assert
        expect(ttsService.isInitialized, isTrue);
      });

      test('should set default language to English', () async {
        // Act
        await ttsService.initialize();

        // Assert
        expect(ttsService.currentLanguage, equals('en-US'));
      });
    });

    group('speak', () {
      test('should return true when speaking text successfully', () async {
        // Arrange
        await ttsService.initialize();

        // Act
        final result = await ttsService.speak('Hello');

        // Assert
        expect(result, isTrue);
      });

      test('should return false when text is empty', () async {
        // Arrange
        await ttsService.initialize();

        // Act
        final result = await ttsService.speak('');

        // Assert
        expect(result, isFalse);
      });

      test('should not speak when not initialized', () async {
        // Act (without initialization)
        final result = await ttsService.speak('Hello');

        // Assert
        expect(result, isFalse);
      });

      test('should emit speaking state changes', () async {
        // Arrange
        await ttsService.initialize();
        final states = <TTSState>[];
        ttsService.stateStream.listen((state) => states.add(state));

        // Act
        await ttsService.speak('Hello');
        await Future.delayed(const Duration(milliseconds: 100));

        // Assert
        expect(states, isNotEmpty);
      });
    });

    group('speakImmediate', () {
      test('should speak text immediately', () async {
        // Arrange
        await ttsService.initialize();

        // Act
        final result = await ttsService.speakImmediate('Yes');

        // Assert
        expect(result, isTrue);
      });

      test('should interrupt current speech if already speaking', () async {
        // Arrange
        await ttsService.initialize();
        await ttsService.speak('This is a long sentence that takes time');

        // Act
        final result = await ttsService.speakImmediate('Stop');

        // Assert
        expect(result, isTrue);
      });
    });

    group('stop', () {
      test('should stop current speech', () async {
        // Arrange
        await ttsService.initialize();
        await ttsService.speak('This is a long sentence');

        // Act
        await ttsService.stop();

        // Assert
        expect(ttsService.currentState, equals(TTSState.stopped));
      });
    });

    group('setLanguage', () {
      test('should change language successfully', () async {
        // Arrange
        await ttsService.initialize();

        // Act
        final result = await ttsService.setLanguage('es-ES');

        // Assert
        expect(result, isTrue);
        expect(ttsService.currentLanguage, equals('es-ES'));
      });

      test('should return false for invalid language code', () async {
        // Arrange
        await ttsService.initialize();

        // Act
        final result = await ttsService.setLanguage('invalid-LANG');

        // Assert
        expect(result, isFalse);
      });
    });

    group('setSpeechRate', () {
      test('should set speech rate within valid range', () async {
        // Arrange
        await ttsService.initialize();

        // Act
        await ttsService.setSpeechRate(0.8);

        // Assert
        expect(ttsService.speechRate, equals(0.8));
      });

      test('should clamp speech rate to minimum', () async {
        // Arrange
        await ttsService.initialize();

        // Act
        await ttsService.setSpeechRate(0.1);

        // Assert
        expect(ttsService.speechRate, greaterThanOrEqualTo(0.5));
      });

      test('should clamp speech rate to maximum', () async {
        // Arrange
        await ttsService.initialize();

        // Act
        await ttsService.setSpeechRate(5.0);

        // Assert
        expect(ttsService.speechRate, lessThanOrEqualTo(2.0));
      });
    });

    group('setVolume', () {
      test('should set volume within valid range', () async {
        // Arrange
        await ttsService.initialize();

        // Act
        await ttsService.setVolume(0.7);

        // Assert
        expect(ttsService.volume, equals(0.7));
      });

      test('should clamp volume to 0.0 minimum', () async {
        // Arrange
        await ttsService.initialize();

        // Act
        await ttsService.setVolume(-0.5);

        // Assert
        expect(ttsService.volume, equals(0.0));
      });

      test('should clamp volume to 1.0 maximum', () async {
        // Arrange
        await ttsService.initialize();

        // Act
        await ttsService.setVolume(1.5);

        // Assert
        expect(ttsService.volume, equals(1.0));
      });
    });

    group('setPitch', () {
      test('should set pitch within valid range', () async {
        // Arrange
        await ttsService.initialize();

        // Act
        await ttsService.setPitch(1.2);

        // Assert
        expect(ttsService.pitch, equals(1.2));
      });

      test('should clamp pitch to minimum', () async {
        // Arrange
        await ttsService.initialize();

        // Act
        await ttsService.setPitch(0.1);

        // Assert
        expect(ttsService.pitch, greaterThanOrEqualTo(0.5));
      });

      test('should clamp pitch to maximum', () async {
        // Arrange
        await ttsService.initialize();

        // Act
        await ttsService.setPitch(5.0);

        // Assert
        expect(ttsService.pitch, lessThanOrEqualTo(2.0));
      });
    });

    group('getAvailableLanguages', () {
      test('should return list of available languages', () async {
        // Arrange
        await ttsService.initialize();

        // Act
        final languages = await ttsService.getAvailableLanguages();

        // Assert
        expect(languages, isNotEmpty);
        expect(languages, contains('en-US'));
      });
    });

    group('dispose', () {
      test('should clean up resources', () async {
        // Arrange
        await ttsService.initialize();

        // Act
        await ttsService.dispose();

        // Assert
        expect(ttsService.isInitialized, isFalse);
      });

      test('should stop speech before disposing', () async {
        // Arrange
        await ttsService.initialize();
        await ttsService.speak('Long text');

        // Act
        await ttsService.dispose();

        // Assert
        expect(ttsService.currentState, equals(TTSState.stopped));
      });
    });
  });
}

