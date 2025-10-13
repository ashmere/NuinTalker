import 'dart:async';
import 'package:flutter_tts/flutter_tts.dart';

/// Service for text-to-speech functionality
class TTSService {
  final FlutterTts _flutterTts = FlutterTts();
  
  bool _isInitialized = false;
  String _currentLanguage = 'en-US';
  double _speechRate = 1.0;
  double _volume = 1.0;
  double _pitch = 1.0;
  TTSState _currentState = TTSState.stopped;

  final StreamController<TTSState> _stateController =
      StreamController<TTSState>.broadcast();

  /// Whether the service has been initialized
  bool get isInitialized => _isInitialized;

  /// Current language code
  String get currentLanguage => _currentLanguage;

  /// Current speech rate (0.5 - 2.0)
  double get speechRate => _speechRate;

  /// Current volume (0.0 - 1.0)
  double get volume => _volume;

  /// Current pitch (0.5 - 2.0)
  double get pitch => _pitch;

  /// Current TTS state
  TTSState get currentState => _currentState;

  /// Stream of TTS state changes
  Stream<TTSState> get stateStream => _stateController.stream;

  /// Initializes the TTS service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Set up completion handlers
      _flutterTts.setStartHandler(() {
        _updateState(TTSState.speaking);
      });

      _flutterTts.setCompletionHandler(() {
        _updateState(TTSState.completed);
      });

      _flutterTts.setErrorHandler((msg) {
        _updateState(TTSState.error);
      });

      _flutterTts.setCancelHandler(() {
        _updateState(TTSState.stopped);
      });

      // Set default values
      await _flutterTts.setLanguage(_currentLanguage);
      await _flutterTts.setSpeechRate(_speechRate);
      await _flutterTts.setVolume(_volume);
      await _flutterTts.setPitch(_pitch);

      _isInitialized = true;
    } catch (e) {
      _isInitialized = false;
      rethrow;
    }
  }

  /// Speaks the given text
  Future<bool> speak(String text) async {
    if (!_isInitialized) return false;
    if (text.isEmpty) return false;

    try {
      await _flutterTts.speak(text);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Speaks text immediately, interrupting any current speech
  Future<bool> speakImmediate(String text) async {
    if (!_isInitialized) return false;
    if (text.isEmpty) return false;

    try {
      // Stop current speech if any
      if (_currentState == TTSState.speaking) {
        await _flutterTts.stop();
      }
      
      await _flutterTts.speak(text);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Stops the current speech
  Future<void> stop() async {
    if (!_isInitialized) return;

    try {
      await _flutterTts.stop();
      _updateState(TTSState.stopped);
    } catch (e) {
      // Silently fail
    }
  }

  /// Sets the language for TTS
  Future<bool> setLanguage(String languageCode) async {
    if (!_isInitialized) return false;

    try {
      // Basic validation of language code format
      if (!languageCode.contains('-') || languageCode.length < 5) {
        return false;
      }

      final result = await _flutterTts.setLanguage(languageCode);
      if (result == 1) {
        _currentLanguage = languageCode;
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Sets the speech rate (0.5 - 2.0)
  Future<void> setSpeechRate(double rate) async {
    if (!_isInitialized) return;

    // Clamp to valid range
    _speechRate = rate.clamp(0.5, 2.0);
    
    try {
      await _flutterTts.setSpeechRate(_speechRate);
    } catch (e) {
      // Silently fail
    }
  }

  /// Sets the volume (0.0 - 1.0)
  Future<void> setVolume(double vol) async {
    if (!_isInitialized) return;

    // Clamp to valid range
    _volume = vol.clamp(0.0, 1.0);
    
    try {
      await _flutterTts.setVolume(_volume);
    } catch (e) {
      // Silently fail
    }
  }

  /// Sets the pitch (0.5 - 2.0)
  Future<void> setPitch(double p) async {
    if (!_isInitialized) return;

    // Clamp to valid range
    _pitch = p.clamp(0.5, 2.0);
    
    try {
      await _flutterTts.setPitch(_pitch);
    } catch (e) {
      // Silently fail
    }
  }

  /// Gets list of available languages
  Future<List<String>> getAvailableLanguages() async {
    if (!_isInitialized) return [];

    try {
      final languages = await _flutterTts.getLanguages;
      if (languages is List) {
        return languages.cast<String>();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  /// Updates the current state and notifies listeners
  void _updateState(TTSState newState) {
    _currentState = newState;
    _stateController.add(newState);
  }

  /// Disposes of resources
  Future<void> dispose() async {
    if (_currentState == TTSState.speaking) {
      await stop();
    }
    
    _isInitialized = false;
    await _stateController.close();
  }
}

/// TTS states
enum TTSState {
  stopped,
  speaking,
  completed,
  error,
}

