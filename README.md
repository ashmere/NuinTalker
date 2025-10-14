<div align="center">
  <img src="images/logo.png" alt="NuinTalker Logo" width="200"/>
  <h1>NuinTalker</h1>
  <p><em>Nuin (Ash Tree) - Symbol of Communication in Ogham</em></p>
</div>

An offline AAC (Augmentative and Alternative Communication) application that enables users with speech difficulties to communicate using eye tracking, head tracking, and multiple selection methods.

## Features

### Tracking Methods
- 👁️ **Eye Tracking**: Uses front-facing camera with ML Kit Face Detection for offline gaze tracking
- 👤 **Head Tracking**: Alternative movement method using head position
- 🎯 **Adjustable Sensitivity**: Fine-tune tracking sensitivity (0.5x to 5.0x) to match your needs

### Selection Methods
- 👁️‍🗨️ **Blink Selection**: Select words/phrases by blinking while looking at them
- 😮 **Mouth Opening**: Alternative selection by opening and closing your mouth
- ⏱️ **Dwell Selection**: Auto-select by gazing at items for a configurable duration (0.25s - 5.0s)

### Communication Features
- 🔊 **Dual Speech Output**: Immediately speaks selected words AND adds them to a sentence builder
- 🎨 **Customizable Vocabulary**: YAML-based configuration for easy word/phrase customization
- 📂 **Hierarchical Categories**: Support for nested categories (e.g., Food → Water, Hungry)
- 🏠 **Easy Navigation**: Home and Back buttons for smooth category browsing

### Technical Features
- 📱 **Fully Offline**: All processing happens locally on the device - no internet required
- 🤖 **Android Optimized**: Designed for Android tablets and phones with front-facing cameras
- ⚙️ **Configurable Grid**: Adjust rows (2-6) and columns (2-4) to fit your screen and needs
- 🔋 **Battery Optimized**: Configurable camera resolution and frame rate for power efficiency
- 🌙 **Screen Always On**: Keeps display active during use

## Inspired By

This project is inspired by [BlinkSpeak](https://github.com/ketabbase/BlinkSpeak), expanding on the concept with hierarchical categories and customizable vocabularies.

## Requirements

### Device Requirements
- Android 5.0 (API 21) or higher
- Front-facing camera
- Recommended: 7-10" tablet for optimal viewing

### Development Requirements
- Flutter 3.35.6 or higher
- Dart 3.9.2 or higher
- Android Studio or VS Code with Flutter extensions

## Installation

### For Users

1. Download the latest APK from the releases page
2. Install on your Android device
3. Grant camera permissions when prompted
4. Start communicating!

### For Developers

1. Clone the repository:
   ```bash
   git clone https://github.com/ashmere/NuinTalker.git
   cd NuinTalker
   ```

2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. Run the app:
   ```bash
   flutter run
   ```

## Usage

### Initial Setup
1. **Grant Permissions**: Allow camera access when first launching the app
2. **Position Yourself**: Sit 30-50cm from the camera with good lighting
3. **Configure Settings** (tap ⚙️ icon in bottom-right):
   - Choose tracking method: Eye or Head
   - Choose selection method: Blink, Mouth, or Dwell
   - Adjust tracking sensitivity
   - Set grid size (rows/columns)
   - Configure dwell time if using dwell selection
   - Adjust camera resolution and FPS for battery life

### Basic Communication
1. **Look at Words**: Gaze at a word/phrase to highlight it
   - With Blink: Blink to select
   - With Mouth: Open and close your mouth to select
   - With Dwell: Wait for the configured time to auto-select
2. **Hear & Build**: The word is spoken immediately and added to the sentence builder
3. **Navigate Categories**: Select category cards to explore more words, use Back button to return
4. **Speak Sentence**: Select the "Speak" button to speak the complete sentence
5. **Clear Sentence**: Select the "Clear" button to start a new sentence

## Customizing Vocabulary

Vocabulary is configured using YAML files in `assets/config/`. See [VOCABULARY_GUIDE.md](docs/VOCABULARY_GUIDE.md) for detailed instructions.

### Simple Example

```yaml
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
```

### Hierarchical Example

```yaml
version: "1.0"
layout: "grid"
columns: 3
items:
  - id: "food_category"
    text: "Food"
    type: "category"
    children:
      - id: "water"
        text: "Water"
        type: "word"
      - id: "hungry"
        text: "I'm hungry"
        type: "phrase"
```

## Development

This project follows **Test-Driven Development (TDD)** practices. See [claude.md](claude.md) for detailed development guidelines.

### Running Tests

```bash
# Run all tests
flutter test

# Run tests with coverage
flutter test --coverage

# Run integration tests
flutter test integration_test/
```

### Architecture

NuinTalker uses the MVVM (Model-View-ViewModel) pattern with Provider for state management:

- **Models**: Data structures for AAC items, configuration, and gaze points
- **Services**: Business logic layer
  - `movement_tracker_service.dart`: Eye and head tracking
  - `selector_detector_service.dart`: Blink and mouth detection
  - `tts_service.dart`: Text-to-speech
  - `config_loader.dart`: YAML configuration parsing
- **Providers**: State management coordinating services and UI (`app_state.dart`)
- **Widgets**: Reusable UI components (AAC grid, sentence builder, camera overlay)
- **Screens**: Full-page views (main screen, settings screen)

## Troubleshooting

### Face Not Detected
- Ensure adequate lighting
- Check camera permissions in device settings
- Clean camera lens
- Position yourself 30-50cm from the camera
- Try a different angle or background

### Inaccurate Tracking
- **Adjust Sensitivity**: Open settings (⚙️) and adjust tracking sensitivity (try 1.5x - 2.5x)
- **Switch Methods**: Try head tracking if eye tracking isn't working well
- **Distance**: Maintain optimal distance of 30-50cm from camera
- **Lighting**: Ensure face is evenly lit, avoid backlighting
- **Stability**: Keep your head relatively still while using eye tracking

### Selection Not Working
- **Blink Mode**: Blink deliberately and fully close eyes
- **Mouth Mode**: Open mouth wider and ensure full open-then-close motion
- **Dwell Mode**: Ensure you're looking at the same spot long enough (adjust dwell time in settings)
- **Debouncing**: Wait ~1 second between selections to avoid double-triggers

### Performance Issues
- **Reduce Camera Resolution**: Open settings → change to "low" resolution
- **Increase Frame Skip**: Open settings → set frame skip to 3 or 4
- **Close Background Apps**: Free up device resources
- **Restart the App**: Fresh start can resolve temporary issues

## Roadmap

### Completed ✅
- [x] Multiple selection methods (blink, mouth, dwell)
- [x] Head tracking as alternative to eye tracking
- [x] Adjustable dwell time settings
- [x] Configurable grid layout
- [x] Battery optimization settings
- [x] Adjustable tracking sensitivity

### Planned
- [ ] Calibration system for improved gaze accuracy
- [ ] Multi-language support
- [ ] Word prediction with AI
- [ ] Custom color themes and UI customization
- [ ] Usage statistics (local only, privacy-focused)
- [ ] Import/export vocabulary configurations
- [ ] Voice selection (choose TTS voice)
- [ ] Switch access support for physical switches

## Contributing

Contributions are welcome! Please:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Write tests for your changes (TDD approach)
4. Ensure all tests pass (`flutter test`)
5. Commit using conventional commits (`git commit -m 'feat: add amazing feature'`)
6. Push to the branch (`git push origin feature/amazing-feature`)
7. Open a Pull Request

## License

This project is licensed under the Apache License 2.0 - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- Inspired by [BlinkSpeak](https://github.com/ketabbase/BlinkSpeak) & [Narbefoundation](https://narbefoundation.org/)
- Built with [Flutter](https://flutter.dev/)
- Uses [Google ML Kit](https://developers.google.com/ml-kit) for face detection
- AAC best practices from [ASHA](https://www.asha.org/practice-portal/professional-issues/augmentative-and-alternative-communication/)

## Support

For questions, issues, or feature requests, please open an issue on GitHub.

---

**Note**: This app is designed to assist communication but should be used under the guidance of speech-language professionals when appropriate.
