import 'dart:async';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:camera/camera.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../models/aac_config.dart';
import '../models/aac_item.dart';
import '../models/gaze_point.dart';
import '../services/config_loader.dart';
import '../services/movement_tracker_service.dart';
import '../services/selector_detector_service.dart';
import '../services/tts_service.dart';

/// Main app state provider
class AppState extends ChangeNotifier {
  // Services
  final ConfigLoader _configLoader = ConfigLoader();
  final MovementTrackerService _movementTracker = MovementTrackerService();
  final SelectorDetectorService _selectorDetector = SelectorDetectorService();
  final TTSService _ttsService = TTSService();

  // State
  AACConfig? _currentConfig;
  List<AACItem> _currentItems = [];
  final List<AACItem> _selectedItems = [];
  GazePoint? _currentGazePoint;
  final List<List<AACItem>> _navigationStack = []; // Stack of item lists for navigation
  
  // Gaze smoothing for better tracking
  final List<GazePoint> _gazeHistory = [];
  static const int _maxGazeHistory = 10; // Increased from 6 to 10 for smoother, less jumpy tracking
  
  // Camera
  CameraController? _cameraController;
  bool _isProcessing = false;
  int _frameCounter = 0; // For frame skipping to save battery
  
  // Debug state
  bool _faceDetected = false;
  bool _blinkDetected = false;
  DateTime? _lastBlinkTime;
  
  // Face detection buffering (to smooth out intermittent failures)
  int _consecutiveNoFaceFrames = 0;
  static const int _maxNoFaceFramesBeforeLost = 10; // Allow 10 failed frames before considering face lost
  
  // Selection method
  SelectionMethod _selectionMethod = SelectionMethod.dwell; // DEFAULT: Dwell (primary for toddler-level users)
  
  // Movement method
  MovementMethod _movementMethod = MovementMethod.eye; // DEFAULT: Eye tracking (primary method)
  
  // Grid layout configuration
  int _gridColumns = 3; // Default 3 columns
  int _gridRows = 4; // Default 4 rows
  
  // Display options
  bool _showCameraPreview = false; // Default off
  bool _showGazeCursor = true; // Default on for debugging
  bool _showStatusIndicator = false; // Default off (no face/ready status)
  double _eyeTrackingSensitivity = 1.0; // Default sensitivity 1.0 (user reports 0.75-1.0 works best)
  
  // Camera settings
  ResolutionPreset _cameraResolution = ResolutionPreset.high; // 720p for debugging/testing tracking accuracy
  int _cameraFrameSkip = 1; // Process every frame = ~30 FPS (for testing)
  
  // Dwell selection settings
  double _dwellTime = 1.5; // DEFAULT: 1.5 seconds (reduce accidental triggers, in seconds, 0.25 to 5.0)
  
  // Gaze tracking for item selection
  AACItem? _hoveredItem;
  DateTime? _hoverStartTime;
  static const Duration _hoverDuration = Duration(milliseconds: 500);
  static const Duration _blinkCooldown = Duration(milliseconds: 1800); // 1.8 seconds between intentional blinks (balanced filtering)
  
  // Subscriptions
  StreamSubscription<SelectorEvent>? _selectorSubscription;

  // Getters
  AACConfig? get currentConfig => _currentConfig;
  List<AACItem> get currentItems => _currentItems;
  List<AACItem> get selectedItems => List.unmodifiable(_selectedItems);
  GazePoint? get currentGazePoint => _currentGazePoint;
  bool get canGoBack => _navigationStack.isNotEmpty;
  CameraController? get cameraController => _cameraController;
  bool get faceDetected => _faceDetected;
  bool get blinkDetected => _blinkDetected;
  SelectionMethod get selectionMethod => _selectionMethod;
  MovementMethod get movementMethod => _movementMethod;
  int get gridColumns => _gridColumns;
  int get gridRows => _gridRows;
  bool get showCameraPreview => _showCameraPreview;
  bool get showGazeCursor => _showGazeCursor;
  bool get showStatusIndicator => _showStatusIndicator;
  double get eyeTrackingSensitivity => _eyeTrackingSensitivity;
  ResolutionPreset get cameraResolution => _cameraResolution;
  int get cameraFrameSkip => _cameraFrameSkip;
  double get dwellTime => _dwellTime;

  /// Initializes the app state
  Future<void> initialize() async {
    // Initialize native MediaPipe first
    await _movementTracker.initialize();
    
    // Load configuration
    _currentConfig = await _configLoader.loadFromAsset('assets/config/default.yaml');
    _currentItems = _currentConfig!.items;
    _selectionMethod = _currentConfig!.selectionMethod;
    _movementMethod = _currentConfig!.movementMethod;

    // Initialize TTS
    await _ttsService.initialize();

    // Subscribe to selector events (blink/mouth gestures)
    _selectorSubscription = _selectorDetector.selectorStream.listen(_onSelectorDetected);

    notifyListeners();
  }

  /// Initializes the camera
  Future<void> initializeCamera() async {
    try {
      final cameras = await availableCameras();
      final frontCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      _cameraController = CameraController(
        frontCamera,
        _cameraResolution, // Configurable resolution
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420, // YUV420 (NV21 on Android)
      );

      await _cameraController!.initialize();
      
      // Keep screen awake while app is active
      await WakelockPlus.enable();
      debugPrint('Screen wakelock enabled');
      
      debugPrint('Camera initialized: ${_cameraController!.value.previewSize}');
      debugPrint('Camera sensor orientation: ${frontCamera.sensorOrientation}°');
      debugPrint('Camera lens direction: ${frontCamera.lensDirection}');
      
      // Start image stream for face detection
      try {
        await _cameraController!.startImageStream(_processCameraImage);
        debugPrint('Image stream started successfully');
      } catch (streamError) {
        debugPrint('Error starting image stream: $streamError');
        // Try to continue without image stream - camera preview will still work
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Error initializing camera: $e');
      rethrow;
    }
  }

  /// Processes camera images for face detection
  Future<void> _processCameraImage(CameraImage image) async {
    if (_isProcessing) return;
    
    // Frame skipping: only process every Nth frame to save battery (configurable)
    _frameCounter++;
    if (_frameCounter % _cameraFrameSkip != 0) {
      return; // Skip this frame
    }
    
    _isProcessing = true;

    try {
      // Log image details occasionally
      if (DateTime.now().second % 10 == 0 && DateTime.now().millisecond < 100) {
        debugPrint('Processing camera image: ${image.width}x${image.height}, format: ${image.format.group}');
      }
      
      // Detect faces using native MediaPipe (conversion happens in native code)
      final meshes = await _movementTracker.detectFaces(image);
      
      if (meshes.isNotEmpty) {
        // Face detected! Reset failure counter
        _consecutiveNoFaceFrames = 0;
        _faceDetected = true;
        final mesh = meshes.first; // Use first face mesh
        
        // Process for selection gesture detection (blink/mouth)
        _selectorDetector.processEyeData(mesh);
        
        // Calculate gaze point with logical screen dimensions (not physical pixels)
        // Must use logical pixels to match UI layout, not physical pixels
        final devicePixelRatio = window.devicePixelRatio;
        final screenWidth = (window.physicalSize.width / devicePixelRatio).toInt();
        final screenHeight = (window.physicalSize.height / devicePixelRatio).toInt();
        final rawGazePoint = _movementTracker.calculateGazePoint(
          mesh,
          screenWidth,
          screenHeight,
          movementMethod: _movementMethod,
          sensitivity: _eyeTrackingSensitivity,
        );
        
        // Apply smoothing to reduce jitter
        if (rawGazePoint != null) {
          _gazeHistory.add(rawGazePoint);
          if (_gazeHistory.length > _maxGazeHistory) {
            _gazeHistory.removeAt(0);
          }
          
          // Weighted average - recent points have more influence for responsiveness
          double totalWeight = 0;
          double weightedX = 0;
          double weightedY = 0;
          double weightedConfidence = 0;
          
          for (int i = 0; i < _gazeHistory.length; i++) {
            // Linear weighting: newer points get more weight
            final weight = (i + 1).toDouble();
            totalWeight += weight;
            weightedX += _gazeHistory[i].x * weight;
            weightedY += _gazeHistory[i].y * weight;
            weightedConfidence += _gazeHistory[i].confidence * weight;
          }
          
          _currentGazePoint = GazePoint(
            x: weightedX / totalWeight,
            y: weightedY / totalWeight,
            timestamp: DateTime.now(),
            confidence: weightedConfidence / totalWeight,
          );
        }
        
        notifyListeners();
      } else {
        // No face detected in this frame
        // But only mark as lost after several consecutive failures (smoothing)
        _consecutiveNoFaceFrames++;
        
        if (_consecutiveNoFaceFrames >= _maxNoFaceFramesBeforeLost) {
          // Face truly lost after multiple failures
          if (_faceDetected) {
            _faceDetected = false;
            _currentGazePoint = null;
            _gazeHistory.clear(); // Clear history when face is lost
            notifyListeners();
          }
        } else {
          // Keep using last known gaze point for now (smoothing)
          // Don't update UI, just continue with cached state
        }
      }
    } catch (e) {
      // Log but don't crash - camera stream errors are common on emulators
      if (e.toString().contains('Bad position') || e.toString().contains('IllegalArgumentException')) {
        // Known emulator camera issue - stop trying to process
        debugPrint('Camera stream incompatible with emulator. Consider testing on real device.');
        try {
          await _cameraController?.stopImageStream();
        } catch (_) {}
      } else {
        debugPrint('Error processing camera image: $e');
      }
    } finally {
      _isProcessing = false;
    }
  }

  // NOTE: Image conversion is now handled in native code (MediaPipeHandler.kt)
  // No need for InputImage conversion in Dart

  /// Handles selection gesture detection (blink/mouth)
  void _onSelectorDetected(SelectorEvent event) {
    // Only process if gesture type matches current selection method
    if (_selectionMethod == SelectionMethod.blink && event.gestureType != GestureType.blink) {
      return;
    }
    if (_selectionMethod == SelectionMethod.mouth && event.gestureType != GestureType.mouth) {
      return;
    }
    
    final now = DateTime.now();
    
    // Check if enough time has passed since last gesture (ignore rapid gestures)
    if (_lastBlinkTime != null && 
        now.difference(_lastBlinkTime!) < _blinkCooldown) {
      debugPrint('Gesture ignored - too soon after last gesture (${now.difference(_lastBlinkTime!).inMilliseconds}ms)');
      return;
    }
    
    debugPrint('Intentional ${event.gestureType.name} detected at ${event.timestamp}');
    
    // Set blink indicator (reusing for both gesture types)
    _blinkDetected = true;
    _lastBlinkTime = now;
    notifyListeners();
    
    // Reset blink indicator after 300ms
    Future.delayed(const Duration(milliseconds: 300), () {
      _blinkDetected = false;
      notifyListeners();
    });
    
    // Select the currently hovered item
    if (_hoveredItem != null) {
      debugPrint('Selecting item on ${event.gestureType.name}: ${_hoveredItem!.text}');
      selectItem(_hoveredItem!);
    } else {
      debugPrint('No item hovered during ${event.gestureType.name}');
    }
  }
  
  /// Determines which item (if any) is being looked at
  void updateHoveredItem(AACItem? item) {
    if (item != _hoveredItem) {
      _hoveredItem = item;
      _hoverStartTime = item != null ? DateTime.now() : null;
      
      if (item != null) {
        debugPrint('Now hovering: ${item.text}');
        
        // If selection method is dwell, schedule auto-selection after dwell time
        if (_selectionMethod == SelectionMethod.dwell) {
          final dwellDuration = Duration(milliseconds: (_dwellTime * 1000).round());
          Future.delayed(dwellDuration, () {
            // Check if still hovering on the same item after dwell time
            if (_hoveredItem == item && _hoverStartTime != null) {
              final elapsed = DateTime.now().difference(_hoverStartTime!);
              if (elapsed >= dwellDuration) {
                debugPrint('Dwell selection triggered for: ${item.text} after ${elapsed.inMilliseconds}ms');
                selectItem(item);
              }
            }
          });
        }
      }
    }
  }

  /// Selects an AAC item
  Future<void> selectItem(AACItem item) async {
    // If it's a back button, go home
    if (item.type == AACItemType.back) {
      debugPrint('Back button selected');
      goHome();
      return;
    }
    
    // If it's a category, navigate into it
    if (item.type == AACItemType.category) {
      debugPrint('Navigating into category: ${item.text}');
      _navigationStack.add(_currentItems); // Save current list
      _currentItems = item.children; // Navigate to children
      notifyListeners();
      return;
    }

    // Add to selected items
    _selectedItems.add(item);
    
    // Speak immediately
    await _ttsService.speakImmediate(item.text);
    
    notifyListeners();
  }

  /// Goes back in navigation
  void goBack() {
    if (_navigationStack.isNotEmpty) {
      debugPrint('Going back in navigation');
      _currentItems = _navigationStack.removeLast(); // Restore previous list
      notifyListeners();
    }
  }
  
  /// Goes back to home (main screen)
  void goHome() {
    if (_navigationStack.isNotEmpty) {
      debugPrint('Going home to main screen');
      _currentItems = _currentConfig!.items; // Return to root items
      _navigationStack.clear(); // Clear entire navigation stack
      notifyListeners();
    }
  }

  /// Clears selected items
  void clearSelection() {
    _selectedItems.clear();
    notifyListeners();
  }

  /// Speaks the full sentence
  Future<void> speakSentence() async {
    if (_selectedItems.isEmpty) return;

    final sentence = _selectedItems.map((item) => item.text).join(' ');
    await _ttsService.speak(sentence);
  }
  
  /// Toggles selection method between blink, mouth, and dwell
  void toggleSelectionMethod() {
    if (_selectionMethod == SelectionMethod.blink) {
      _selectionMethod = SelectionMethod.mouth;
      debugPrint('Selection method changed to: mouth opening');
    } else if (_selectionMethod == SelectionMethod.mouth) {
      _selectionMethod = SelectionMethod.dwell;
      debugPrint('Selection method changed to: dwell (${_dwellTime}s)');
    } else {
      _selectionMethod = SelectionMethod.blink;
      debugPrint('Selection method changed to: blink');
    }
    notifyListeners();
  }
  
  /// Toggles movement method between eye and head tracking
  void toggleMovementMethod() {
    if (_movementMethod == MovementMethod.eye) {
      _movementMethod = MovementMethod.head;
      debugPrint('Movement method changed to: head tracking');
    } else {
      _movementMethod = MovementMethod.eye;
      debugPrint('Movement method changed to: eye tracking');
    }
    notifyListeners();
  }
  
  /// Updates grid layout and display settings
  void updateGridSettings(int columns, int rows, bool showCameraPreview, bool showGazeCursor, bool showStatusIndicator, double sensitivity, ResolutionPreset cameraResolution, int frameSkip, double dwellTime) {
    // Validate inputs
    if (columns < 2 || columns > 6 || rows < 2 || rows > 8) {
      debugPrint('Invalid grid settings: columns=$columns, rows=$rows');
      return;
    }
    
    if (sensitivity < 0.5 || sensitivity > 5.0) {
      debugPrint('Invalid sensitivity: $sensitivity (must be 0.5-5.0)');
      return;
    }
    
    if (frameSkip < 1 || frameSkip > 5) {
      debugPrint('Invalid frame skip: $frameSkip (must be 1-5)');
      return;
    }
    
    if (dwellTime < 0.25 || dwellTime > 5.0) {
      debugPrint('Invalid dwell time: $dwellTime (must be 0.25-5.0)');
      return;
    }
    
    _gridColumns = columns;
    _gridRows = rows;
    _showCameraPreview = showCameraPreview;
    _showGazeCursor = showGazeCursor;
    _showStatusIndicator = showStatusIndicator;
    _eyeTrackingSensitivity = sensitivity;
    _dwellTime = dwellTime;
    
    // Check if camera settings changed - need to reinitialize camera
    bool cameraSettingsChanged = (_cameraResolution != cameraResolution || _cameraFrameSkip != frameSkip);
    _cameraResolution = cameraResolution;
    _cameraFrameSkip = frameSkip;
    
    debugPrint('Settings updated: ${columns}x$rows cards, preview=$showCameraPreview, cursor=$showGazeCursor, status=$showStatusIndicator, sensitivity=$sensitivity, resolution=$cameraResolution, frameSkip=$frameSkip, dwellTime=${dwellTime}s');
    
    // Reinitialize camera if settings changed
    if (cameraSettingsChanged && _cameraController != null) {
      debugPrint('Camera settings changed - reinitializing camera');
      initializeCamera();
    }
    
    notifyListeners();
  }
  
  /// Sets calibration offset for eye tracking
  void setCalibrationOffset(double offsetX, double offsetY) {
    _movementTracker.setCalibrationOffset(offsetX, offsetY);
    debugPrint('📍 Calibration applied: offset(${offsetX.toStringAsFixed(3)}, ${offsetY.toStringAsFixed(3)})');
    notifyListeners();
  }
  
  /// Resets calibration to default
  void resetCalibration() {
    _movementTracker.resetCalibration();
    debugPrint('🔄 Calibration reset to default');
    notifyListeners();
  }

  /// Resets tracking state to screen center (for delta tracking)
  void resetTracking() {
    _movementTracker.resetTracking();
    debugPrint('🔄 Tracking state reset to screen center');
    notifyListeners();
  }
  
  /// Gets current calibration offset
  Map<String, double> getCalibrationOffset() {
    return _movementTracker.getCalibrationOffset();
  }
  
  /// Gets recent iris measurements for debugging
  List<Map<String, double>> getRecentIrisMeasurements() {
    return _movementTracker.getRecentIrisMeasurements();
  }

  @override
  void dispose() {
    _selectorSubscription?.cancel();
    _cameraController?.dispose();
    _movementTracker.dispose();
    _selectorDetector.dispose();
    _ttsService.dispose();
    WakelockPlus.disable(); // Allow screen to sleep again
    super.dispose();
  }
}

