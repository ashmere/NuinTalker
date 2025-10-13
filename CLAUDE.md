# NuinTalker Development Guide

## Project Purpose

NuinTalker is an offline AAC (Augmentative and Alternative Communication) application designed to help individuals with speech difficulties communicate using eye tracking and blink detection. The app provides a simple, intuitive interface where users can select words or phrases by looking at them and blinking.

### Key Features
- **Offline Operation**: All processing happens locally on the device
- **Eye Tracking**: Uses front-facing camera with ML Kit Face Detection for gaze tracking
- **Blink Selection**: Users select items by blinking while gazing at them
- **Dual Speech Output**: Immediately speaks selected words AND adds them to a sentence builder
- **Customizable Vocabulary**: YAML-based configuration for easy customization
- **Hierarchical Categories**: Support for nested word categories (e.g., Food → Water, Apple)
- **Android Tablet Optimized**: Designed for 7-10" tablets with front-facing cameras

## Architecture Overview (MVVM Pattern)

```
lib/
├── main.dart                    # App entry point, setup
├── models/                      # Data models
│   ├── aac_item.dart           # Word/phrase/category model
│   ├── aac_config.dart         # Configuration model
│   └── gaze_point.dart         # Eye tracking coordinate model
├── services/                    # Business logic layer
│   ├── config_loader.dart      # YAML configuration parser
│   ├── eye_tracker_service.dart # ML Kit face detection & gaze calculation
│   ├── selector_detector_service.dart # Selection gesture detection (blink/mouth)
│   └── tts_service.dart        # Text-to-speech management
├── providers/                   # State management (Provider/Riverpod)
│   └── app_state.dart          # App-wide state coordination
├── widgets/                     # UI components
│   ├── aac_grid.dart           # Main grid display
│   ├── sentence_builder.dart   # Top bar with selected words
│   └── camera_overlay.dart     # Camera preview (optional)
└── screens/                     # Full-screen views
    └── main_screen.dart        # Primary AAC interface

assets/
└── config/
    ├── default.yaml            # Default vocabulary
    └── categories.yaml         # Example hierarchical config
```

## TDD Workflow Guidelines

### Red-Green-Refactor Cycle

1. **RED**: Write a failing test first
   - Define expected behavior
   - Run test to ensure it fails (proves test works)

2. **GREEN**: Write minimal code to pass the test
   - Focus on making test pass, not perfection
   - Don't add extra features

3. **REFACTOR**: Clean up code while keeping tests green
   - Improve structure
   - Remove duplication
   - Ensure all tests still pass

### Test Structure

```dart
// Arrange: Set up test data and mocks
final service = MyService();
final mockDependency = MockDependency();

// Act: Execute the function being tested
final result = service.doSomething(mockDependency);

// Assert: Verify the expected outcome
expect(result, equals(expectedValue));
```

### Testing Best Practices

- **Unit Tests**: Test individual classes/functions in isolation
  - Use mocks for dependencies
  - Focus on pure logic
  - Fast execution (<1ms each)

- **Widget Tests**: Test UI components
  - Use `testWidgets()` for Flutter widgets
  - Mock services and providers
  - Test user interactions

- **Integration Tests**: Test complete flows
  - Minimal mocking
  - Test real device capabilities (camera, TTS)
  - Run on actual devices/emulators

### Test Naming Convention

```dart
test('should return list of items when config is valid', () { ... });
test('should throw exception when config file is missing', () { ... });
test('should detect blink when eye aspect ratio changes', () { ... });
```

## Eye Tracking Technical Approach

### ML Kit Face Detection

We use Google ML Kit Face Detection (not Face Mesh) for simplicity:

**Advantages:**
- Simpler API than MediaPipe
- Offline after initial model download
- Good enough accuracy for AAC use case
- Lower computational overhead
- Built-in landmark detection

**Process Flow:**

1. **Face Detection**
   ```
   Camera Frame → ML Kit → Face Detected → Landmarks Extracted
   ```

2. **Gaze Point Calculation**
   ```
   Eye Landmarks → Eye Center Calculation → Screen Mapping → Gaze Point (x, y)
   ```

3. **Blink Detection**
   ```
   Eye Landmarks → Eye Aspect Ratio → Threshold Check → Blink Event
   ```

### Eye Aspect Ratio (EAR) Formula

```
EAR = (vertical1 + vertical2) / (2 * horizontal)
```

- **Open Eye**: EAR ≈ 0.25-0.30
- **Closed Eye**: EAR < 0.15
- **Blink Detected**: EAR drops below threshold, then rises back

### Calibration Strategy (Future Enhancement)

1. Show 9-point grid
2. User gazes at each point
3. Calculate offset mapping
4. Store calibration data
5. Apply correction to gaze points

## YAML Configuration Schema

### Basic Grid Configuration

```yaml
version: "1.0"
layout: "grid"
columns: 3
rows: 3
items:
  - id: "yes"
    text: "Yes"
    type: "word"
    
  - id: "no"
    text: "No"
    type: "word"
    
  - id: "help"
    text: "Help"
    type: "word"
```

### Hierarchical Configuration

```yaml
version: "1.0"
layout: "grid"
columns: 3
items:
  - id: "food_category"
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
        
  - id: "feelings_category"
    text: "Feelings"
    type: "category"
    icon: "😊"
    children:
      - id: "happy"
        text: "I feel happy"
        type: "phrase"
      - id: "sad"
        text: "I feel sad"
        type: "phrase"
```

### Field Definitions

- **version**: Schema version (currently "1.0")
- **layout**: "grid" or "list"
- **columns**: Number of columns in grid (2-4 recommended)
- **rows**: Optional, auto-calculated if not specified
- **items**: Array of AAC items
  - **id**: Unique identifier
  - **text**: Display text (also spoken)
  - **type**: "word" | "phrase" | "category"
  - **icon**: Optional emoji or icon name
  - **children**: Array of child items (for categories)

## Testing Strategy

### Test Coverage Goals

- **Unit Tests**: >80% code coverage
- **Widget Tests**: All custom widgets
- **Integration Tests**: Critical user paths

### Test Organization

```
test/
├── models/
│   ├── aac_item_test.dart
│   └── aac_config_test.dart
├── services/
│   ├── config_loader_test.dart
│   ├── eye_tracker_test.dart
│   ├── blink_detector_test.dart
│   └── tts_service_test.dart
├── providers/
│   └── app_state_test.dart
└── widgets/
    ├── aac_grid_test.dart
    └── sentence_builder_test.dart

integration_test/
└── app_test.dart
```

### Mock Strategies

- **Camera Stream**: Use fake image streams for testing
- **ML Kit**: Mock face detection results
- **TTS**: Mock speech output (verify calls, don't actually speak)
- **File System**: Use in-memory YAML for config tests

### Continuous Testing

```bash
# Run all tests
flutter test

# Run tests with coverage
flutter test --coverage

# Run integration tests
flutter test integration_test/

# Watch mode (requires external tool)
flutter test --watch
```

## Development Workflow

### 1. Start with Tests

Always write tests before implementation:

```bash
# Create test file
touch test/services/my_service_test.dart

# Write failing test
# Implement feature
# Verify test passes
```

### 2. Commit Conventions

Use Conventional Commits:

```
feat: add blink detection service
fix: correct gaze point calculation
test: add unit tests for config loader
docs: update YAML schema documentation
refactor: extract gaze calculation logic
```

### 3. Branch Strategy

- `main`: Production-ready code
- `develop`: Integration branch
- `feature/*`: New features
- `fix/*`: Bug fixes
- `test/*`: Test improvements

### 4. Code Review Checklist

- [ ] All tests pass
- [ ] New tests added for new features
- [ ] Code follows Dart style guide
- [ ] No linter warnings
- [ ] Documentation updated
- [ ] Performance acceptable (camera at 15+ FPS)

## Performance Considerations

### Camera Processing

- **Target**: 15-30 FPS for smooth tracking
- **Optimization**: Process every other frame if needed
- **Resolution**: 640x480 sufficient for face detection

### ML Kit Model

- **First Load**: ~2 seconds to download/initialize
- **Subsequent Runs**: <100ms per frame processing
- **Memory**: ~50MB model size

### Battery Optimization

- **Camera Usage**: Significant battery drain
- **Mitigation**: Provide pause/resume functionality
- **Recommendation**: Keep device plugged in during extended use

## Accessibility Considerations

### UI Design

- **Large Touch Targets**: Minimum 60x60dp (even though we use gaze)
- **High Contrast**: Ensure visibility in various lighting
- **Clear Feedback**: Visual confirmation of selection
- **Simple Layout**: Avoid cluttered screens

### Dwell Time

- **Default**: 500ms hover before highlighting
- **Rationale**: Prevents accidental selections from eye jitter
- **Configurable**: Allow users to adjust (200ms - 1000ms)

### Blink Debouncing

- **Cooldown**: 500ms between blinks
- **Prevents**: Double-selection from extended blinks
- **Adjustable**: Based on user testing

## Troubleshooting Guide

### Common Issues

1. **Face Not Detected**
   - Ensure adequate lighting
   - Check camera permissions
   - Verify device compatibility

2. **Gaze Inaccurate**
   - User too close/far from camera (optimal: 30-50cm)
   - Camera lens dirty
   - Need calibration feature (future)

3. **Blink Not Detected**
   - User blinks too quickly
   - Lighting insufficient
   - Adjust EAR threshold

4. **Performance Issues**
   - Reduce camera resolution
   - Decrease processing frequency
   - Close background apps

## Future Enhancements

1. **Calibration**: 9-point calibration for improved accuracy
2. **Multi-language**: Support for multiple languages
3. **Word Prediction**: AI-based word suggestions
4. **Usage Analytics**: Track most-used words (local only)
5. **Custom Themes**: User-customizable colors/fonts
6. **Export/Import**: Share vocabulary configs
7. **Dwell Time Adjustment**: Per-user customization
8. **Voice Selection**: Multiple TTS voices

## Resources

- [Flutter Documentation](https://docs.flutter.dev/)
- [ML Kit Face Detection](https://developers.google.com/ml-kit/vision/face-detection)
- [AAC Best Practices](https://www.asha.org/practice-portal/professional-issues/augmentative-and-alternative-communication/)
- [TDD in Flutter](https://flutter.dev/docs/testing)

## Getting Help

1. Check this document first
2. Review existing tests for examples
3. Consult Flutter/ML Kit documentation
4. Test on real device when uncertain about camera behavior

