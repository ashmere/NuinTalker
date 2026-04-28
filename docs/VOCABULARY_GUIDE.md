# Vocabulary Customization Guide

> **Heads up**: this doc was written for the previous Flutter implementation. Most of the schema (items, types, categories, fields) carries over to the web app, but the file paths and bundling instructions don't. For the web app, vocab YAMLs live in `public/configs/` and are served as static assets — no bundling required.

## Overview

NuinTalker has two ways of sourcing vocabulary:

1. **YAML files in `public/configs/`** — the original NuinTalker schema, hand-edited by carers. Three ship by default: `toddler.yaml`, `default.yaml`, `categories.yaml`. The schema is documented below.
2. **Open Board Format imports** — `.obf` (single board) and `.obz` (ZIP bundle of boards + images) files, the AAC industry-standard interchange format. Carer imports them via Settings → Imported boards. See the [Importing OBF section](#importing-open-board-format-obf--obz) below.

## File Location (built-in vocab)

Vocabulary files are stored in `public/configs/`. They are served by Vite as static assets — no build step needed; just edit and reload.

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

---

## Importing Open Board Format (OBF / OBZ)

The [Open Board Format](https://www.openboardformat.org/) is the AAC industry-standard interchange format. NuinTalker imports both `.obf` (a single JSON board file) and `.obz` (a ZIP bundle containing multiple boards plus image assets).

### How to import

1. Open Settings (`Cmd+S` / `Ctrl+S`, or visit `/settings` directly).
2. Find the "Imported boards (.obf / .obz)" section.
3. Click the file picker and choose your `.obf` or `.obz` file.
4. The board is parsed and persisted in the browser's IndexedDB. The active vocabulary auto-switches to the new board so you can see it on the Home screen immediately.
5. The imported board appears in the "Vocabulary" dropdown alongside the built-in YAML files (under the "Imported" group).

Imported files **stay on your device** — no upload, no cloud sync. They survive across browser sessions and offline reloads (assuming the imported board uses embedded images, not external URLs).

### Where to find sample boards

- **PrAACtical AAC** — [praacticalaac.org/praactical/core-samples](https://praacticalaac.org/praactical/core-samples/) — clinician-curated core boards (the "PrAACtical Core - 36 words.obf" file is a great starting point).
- **OpenAAC** — [openaac.org](https://www.openaac.org/) — open-source vocabulary catalogue.
- **CoughDrop** public boards — exportable `.obz` bundles from the CoughDrop community library.

### Limitations

- **External image URLs are not fetched on import.** If a board references images by `http://` / `https://` URL rather than embedding them, those cells will fall back to the OBF label text only. Re-export from your authoring tool with images embedded for the best result.
- **Audio (`sounds[]`) is ignored.** NuinTalker uses Web Speech for TTS rather than pre-recorded audio. The OBF spec's `sounds[]` array is parsed and discarded.
- **Multi-board navigation (`load_board`) is parsed but not auto-traversed yet.** A category cell with a `load_board` link is recognised as a category, but dwell-selecting it doesn't yet switch to the linked board. For now, each imported `.obz` board is selectable as its own vocabulary in Settings.

### Schema notes (for OBF authors)

NuinTalker reads the OBF 0.1 spec (`format: "open-board-0.1"`). Mapping from OBF to NuinTalker's internal `AacItem`:

- `buttons[].label` → cell label.
- `buttons[].vocalization` → text spoken on selection (falls back to `label` when missing).
- `buttons[].image_id` → image asset, resolved against the bundle's `images[]`.
- `buttons[].load_board` → marks the cell as a category.
- `buttons[].hidden` → button is skipped.
- `grid.rows` / `grid.columns` / `grid.order` → the grid layout. NuinTalker maps to its closest `gridSize` setting; if the OBF grid exceeds 9 cells, the centre paginates.

