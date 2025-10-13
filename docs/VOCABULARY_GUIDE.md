# Vocabulary Customization Guide

## Overview

NuinTalker uses YAML files to define the words and phrases available in the AAC grid. This makes it easy to customize the vocabulary for different users, languages, or contexts.

## File Location

Vocabulary files are stored in `assets/config/` and must be added to your `pubspec.yaml`:

```yaml
flutter:
  assets:
    - assets/config/
```

## Basic Structure

Every vocabulary file must include these fields:

```yaml
version: "1.0"
layout: "grid"
columns: 3
items:
  - id: "unique_id"
    text: "Display Text"
    type: "word"
```

### Required Fields

- `version`: Schema version (currently "1.0")
- `layout`: Display layout ("grid" or "list")
- `columns`: Number of columns in the grid (2-4 recommended for tablets)
- `items`: Array of AAC items

### Optional Fields

- `rows`: Number of rows (auto-calculated if not specified)

## Item Types

### Word

Single words for basic communication:

```yaml
- id: "yes"
  text: "Yes"
  type: "word"
```

### Phrase

Complete sentences or common expressions:

```yaml
- id: "thank_you"
  text: "Thank you"
  type: "phrase"
```

### Category

Groups of related words/phrases (creates navigation):

```yaml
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
```

## Adding Icons

Use emojis to make items more recognizable:

```yaml
- id: "happy"
  text: "Happy"
  type: "word"
  icon: "😊"
```

**Recommended Icons:**
- Food: 🍎 🍕 🥤 🍞
- Feelings: 😊 😢 😠 😴
- People: 👨 👩 👦 👧
- Places: 🏠 🏫 🏥 🏪
- Actions: 🏃 🎮 📚 🛌

## Complete Example

```yaml
version: "1.0"
layout: "grid"
columns: 3
items:
  # Basic responses
  - id: "yes"
    text: "Yes"
    type: "word"
    
  - id: "no"
    text: "No"
    type: "word"
    
  - id: "maybe"
    text: "Maybe"
    type: "word"
    
  # Common phrases
  - id: "thank_you"
    text: "Thank you"
    type: "phrase"
    
  - id: "i_need_help"
    text: "I need help"
    type: "phrase"
    
  - id: "please_wait"
    text: "Please wait"
    type: "phrase"
    
  # Category with children
  - id: "feelings"
    text: "Feelings"
    type: "category"
    icon: "❤️"
    children:
      - id: "happy"
        text: "I feel happy"
        type: "phrase"
        icon: "😊"
      - id: "sad"
        text: "I feel sad"
        type: "phrase"
        icon: "😢"
      - id: "tired"
        text: "I'm tired"
        type: "phrase"
        icon: "😴"
        
  # Another category
  - id: "needs"
    text: "I Need"
    type: "category"
    icon: "🙏"
    children:
      - id: "water"
        text: "Water"
        type: "word"
      - id: "bathroom"
        text: "Bathroom"
        type: "word"
      - id: "rest"
        text: "Rest"
        type: "word"
```

## Best Practices

### Layout Design

1. **Grid Size**: Use 2-3 columns for mobile, 3-4 for tablets
2. **Item Count**: Keep grids to 9-15 items for easy scanning
3. **Categories**: Group related items logically

### Content Guidelines

1. **Clarity**: Use clear, simple language
2. **Relevance**: Include words/phrases relevant to the user's daily life
3. **Frequency**: Put most-used items on the main screen
4. **Balance**: Mix words, phrases, and categories

### ID Naming

Use descriptive, unique IDs:
- Good: `water`, `i_am_hungry`, `food_category`
- Bad: `item1`, `thing`, `x`

### Text Length

- **Words**: 1-2 words ideal
- **Phrases**: 3-5 words recommended
- **Maximum**: Keep under 10 words for readability

## Common Patterns

### Core Vocabulary

Essential words for every user:

```yaml
items:
  - {id: "yes", text: "Yes", type: "word"}
  - {id: "no", text: "No", type: "word"}
  - {id: "help", text: "Help", type: "word"}
  - {id: "stop", text: "Stop", type: "word"}
  - {id: "more", text: "More", type: "word"}
  - {id: "please", text: "Please", type: "word"}
  - {id: "thank_you", text: "Thank you", type: "phrase"}
```

### Personal Information

```yaml
- id: "personal"
  text: "About Me"
  type: "category"
  icon: "👤"
  children:
    - {id: "name", text: "My name is...", type: "phrase"}
    - {id: "age", text: "I am ... years old", type: "phrase"}
    - {id: "live", text: "I live in...", type: "phrase"}
```

### Medical/Emergency

```yaml
- id: "medical"
  text: "Medical"
  type: "category"
  icon: "🏥"
  children:
    - {id: "pain", text: "I'm in pain", type: "phrase"}
    - {id: "medication", text: "I need medication", type: "phrase"}
    - {id: "doctor", text: "I need a doctor", type: "phrase"}
    - {id: "emergency", text: "Emergency!", type: "phrase"}
```

### Daily Activities

```yaml
- id: "activities"
  text: "Activities"
  type: "category"
  icon: "🎮"
  children:
    - {id: "eat", text: "Eat", type: "word"}
    - {id: "sleep", text: "Sleep", type: "word"}
    - {id: "play", text: "Play", type: "word"}
    - {id: "read", text: "Read", type: "word"}
    - {id: "watch_tv", text: "Watch TV", type: "phrase"}
    - {id: "listen_music", text: "Listen to music", type: "phrase"}
```

## Loading Custom Vocabulary

### In Code

To load a custom vocabulary file:

```dart
final config = await configLoader.loadFromAsset('assets/config/my_custom.yaml');
```

### Switching Vocabularies

Users can switch between different vocabulary sets by loading different files. This is useful for:

- **Context switching**: Home, school, medical settings
- **User profiles**: Different users with different needs
- **Language switching**: Multiple language support

## Validation

The app validates YAML files and will:

1. Use default values for missing optional fields
2. Show errors for invalid YAML syntax
3. Fall back to default vocabulary if file can't be loaded

### Common Errors

**Duplicate IDs:**
```yaml
# BAD - Same ID used twice
- id: "test"
  text: "Test 1"
- id: "test"  # Error!
  text: "Test 2"
```

**Invalid Columns:**
```yaml
# BAD - Must be at least 1
columns: 0  # Error!
```

**Missing Required Fields:**
```yaml
# BAD - Missing 'text' and 'type'
- id: "incomplete"  # Error!
```

## Testing Your Vocabulary

1. **Syntax Check**: Use a YAML validator (e.g., [YAML Lint](http://www.yamllint.com/))
2. **Item Count**: Verify you have items for all IDs referenced in categories
3. **Text Length**: Test on device to ensure text fits in grid cells
4. **Icons**: Verify emojis display correctly on target devices

## Advanced Topics

### Multi-Level Categories

Categories can be nested for complex organization:

```yaml
- id: "communication"
  text: "Communication"
  type: "category"
  children:
    - id: "greetings"
      text: "Greetings"
      type: "category"
      children:
        - {id: "hello", text: "Hello", type: "word"}
        - {id: "goodbye", text: "Goodbye", type: "word"}
```

### Language Variations

Create separate files for different languages:

- `default_en.yaml` - English
- `default_es.yaml` - Spanish
- `default_fr.yaml` - French

### User Profiles

Create vocabulary sets for different users or contexts:

- `user_child.yaml` - Simplified vocabulary
- `user_adult.yaml` - Full vocabulary
- `context_home.yaml` - Home-related words
- `context_school.yaml` - School-related words

## Resources

- [AAC Best Practices](https://www.asha.org/practice-portal/professional-issues/augmentative-and-alternative-communication/)
- [Core Vocabulary Research](https://praacticalaac.org/praactical/core-vocabulary/)
- [Symbol Sets](https://www.symbols-worldwide.com/)

## Getting Help

If you need assistance:

1. Check the [README](../README.md) for basic information
2. Review example configurations in `assets/config/`
3. Open an issue on GitHub with your YAML file

## Contributing

We welcome vocabulary contributions! To share your vocabulary:

1. Create a pull request with your YAML file
2. Include a description of the target audience
3. Ensure all text is appropriate and respectful
4. Test on actual devices before submitting

---

**Remember**: The best vocabulary is one that meets the specific needs of the user. Don't hesitate to customize and experiment!

