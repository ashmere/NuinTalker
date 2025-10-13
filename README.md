# NuinTalker

An offline AAC (Augmentative and Alternative Communication) application that enables users with speech difficulties to communicate using eye tracking and blink detection.

## Features

- 👁️ **Eye Tracking**: Uses front-facing camera with ML Kit Face Detection for offline gaze tracking
- 👁️‍🗨️ **Blink Selection**: Select words/phrases by blinking while looking at them
- 🔊 **Dual Speech Output**: Immediately speaks selected words AND adds them to a sentence builder
- 📱 **Fully Offline**: All processing happens locally on the device - no internet required
- 🎨 **Customizable Vocabulary**: YAML-based configuration for easy word/phrase customization
- 📂 **Hierarchical Categories**: Support for nested categories (e.g., Food → Water, Hungry)
- 🤖 **Android Optimized**: Designed for Android tablets and phones with front-facing cameras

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
   git clone https://github.com/yourusername/NuinTalker.git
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

1. **Grant Permissions**: Allow camera access when first launching the app
2. **Position Yourself**: Sit 30-50cm from the camera with good lighting
3. **Look at Words**: Gaze at a word/phrase for ~500ms to highlight it
4. **Blink to Select**: Blink while gazing at the highlighted item to select it
5. **Hear & Build**: The word is spoken immediately and added to the sentence builder
6. **Speak Sentence**: Look at the "Speak" button and blink to speak the complete sentence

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
- **Services**: Business logic for eye tracking, blink detection, TTS, and config loading
- **Providers**: State management coordinating services and UI
- **Widgets**: Reusable UI components (AAC grid, sentence builder)
- **Screens**: Full-page views

## Troubleshooting

### Face Not Detected
- Ensure adequate lighting
- Check camera permissions in device settings
- Clean camera lens
- Position yourself 30-50cm from the camera

### Inaccurate Gaze Tracking
- Adjust distance from camera (optimal: 30-50cm)
- Ensure face is centered in camera view
- Improve lighting conditions

### Blink Not Detected
- Blink deliberately and fully close eyes
- Adjust lighting if too dim
- Check that face is properly detected first

### Performance Issues
- Close background apps
- Restart the app
- Ensure device has sufficient resources

## Roadmap

- [ ] Calibration system for improved gaze accuracy
- [ ] Multi-language support
- [ ] Word prediction
- [ ] Custom themes
- [ ] Usage statistics (local only)
- [ ] Import/export vocabulary configurations
- [ ] Adjustable dwell time settings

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

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- Inspired by [BlinkSpeak](https://github.com/ketabbase/BlinkSpeak)
- Built with [Flutter](https://flutter.dev/)
- Uses [Google ML Kit](https://developers.google.com/ml-kit) for face detection
- AAC best practices from [ASHA](https://www.asha.org/practice-portal/professional-issues/augmentative-and-alternative-communication/)

## Support

For questions, issues, or feature requests, please open an issue on GitHub.

---

**Note**: This app is designed to assist communication but should be used under the guidance of speech-language professionals when appropriate.
