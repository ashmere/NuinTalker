# Feature Specification: Eye-Dwell MVP

**Feature Branch**: `001-eye-dwell-mvp`
**Created**: 2026-04-26
**Status**: Draft

## Context

This is the v0.1.0 specification for NuinTalker as a web app. It defines the smallest end-to-end product that lets a child select vocabulary by looking at a cell on a laptop screen. Every later feature is additive to this baseline.

## User Scenarios & Testing

### User Story 1 — Child speaks a word by looking at it (Priority: P1)

A child looks at a cell in the AAC grid. After 800 ms of continuous gaze, a ring around the cell completes, the laptop speaks the word, and the word is appended to a sentence bar at the top of the screen.

**Why this priority**: This is the entire point of the product. Without it nothing else matters.

**Independent Test**: Start the app with a stubbed gaze source (Playwright or dev panel). Push gaze coordinates that fall over the "More" cell for `dwellMs + 100` ms. Assert that `speechSynthesis.speak` was called with `"More"` and that the sentence bar shows `"More"`.

**Acceptance Scenarios**:
1. **Given** the home grid is visible, **When** the user gazes continuously at a word cell for `dwellMs`, **Then** the cell's progress ring fills, the word is spoken via TTS, the word is appended to the sentence bar, and the dwell selector enters a `cooldownMs` lock-out.
2. **Given** the user is gazing at a word cell with progress 0.6, **When** their gaze leaves the cell for less than `exitGraceMs`, **Then** progress continues from where it left off when they return.
3. **Given** the user is gazing at a word cell with progress 0.4, **When** their gaze leaves the cell for more than `exitGraceMs`, **Then** progress resets to 0.

### User Story 2 — Child navigates a category (Priority: P1)

The child looks at a category cell (e.g. "Food"). After dwell, the grid replaces with the category's children. A "Back" cell is added so they can return.

**Why this priority**: Vocabulary is hierarchical. Without category navigation we can fit only ~6 words on screen.

**Independent Test**: With the toddler vocabulary loaded, gaze at the "Food" category for `dwellMs`. Assert the grid swaps to the food children and a back cell appears. Gaze at the back cell for `dwellMs`. Assert the original grid is restored.

**Acceptance Scenarios**:
1. **Given** the root grid is visible, **When** the user dwells on a category cell, **Then** the grid switches to its children and a "Back" cell is rendered.
2. **Given** a child grid is visible, **When** the user dwells on the "Back" cell, **Then** the parent grid is restored. The "Back" cell does not speak anything.

### User Story 3 — Carer commits or clears the sentence (Priority: P1)

The carer or child gazes at the "🔊 Speak" cell to read the entire sentence aloud. They gaze at "🧹 Clear" to empty it.

**Why this priority**: Without speak-all the sentence bar is decorative. Clear is needed for a fresh start.

**Independent Test**: Append three words to the sentence bar via dwell, then dwell on Speak. Assert TTS spoke the concatenated string. Dwell on Clear. Assert the sentence bar is empty.

**Acceptance Scenarios**:
1. **Given** the sentence bar contains `["I", "want", "More"]`, **When** the user dwells on the Speak cell, **Then** TTS speaks `"I want More"`.
2. **Given** the sentence bar contains words, **When** the user dwells on the Clear cell, **Then** the sentence bar is emptied. No TTS fires.

### User Story 4 — Carer onboards a fresh install (Priority: P2)

On first launch the carer sees a short mouse/keyboard onboarding: welcome → grant camera → pick vocabulary → calibrate or skip → "hand to child". Subsequent launches go straight to Home.

**Why this priority**: Without onboarding the camera prompt is jarring and the child gets a default vocab they may not want. With it, day one works.

**Acceptance Scenarios**:
1. **Given** no profile exists in IndexedDB, **When** the app loads, **Then** the user sees `/onboarding`, not `/`.
2. **Given** the onboarding completes, **When** the app is reloaded, **Then** the user sees `/`.

### User Story 5 — Carer calibrates gaze (Priority: P2)

The carer (or older child with help) follows a 9-point grid; for each point the system collects samples and fits an affine transform. The transform is stored and applied to subsequent gaze.

**Why this priority**: Without calibration the gaze cursor is offset from where the user is looking. Skippable so day-one isn't blocked by it.

**Acceptance Scenarios**:
1. **Given** calibration is in progress, **When** the user dwells stably (variance < threshold for 500 ms) on each of the 9 points in turn, **Then** the system records 30 samples per point, fits an affine transform via `calibration.fitAffine`, persists it, and returns to Home.
2. **Given** the user clicks "Skip", **Then** the identity transform is stored and Home loads.

### User Story 6 — Carer adjusts settings (Priority: P2)

The carer triggers Carer Lock (4-corner long-press OR `Ctrl+,`). Settings opens. They change dwell time, grid size, vocabulary file, voice, camera device, or toggle the gaze cursor. Changes persist across reloads.

**Why this priority**: One-size-fits-all dwell time and grid won't suit every child. Mandatory for week-one usability, but day-one defaults are fine.

**Acceptance Scenarios**:
1. **Given** the Home screen is visible, **When** the user presses `Ctrl+,`, **Then** the Settings screen opens.
2. **Given** the user changes dwell time to 1200 ms, **When** they return to Home, **Then** the next dwell selection requires 1200 ms.
3. **Given** the user changes vocabulary file, **When** they return to Home, **Then** the new YAML's items are rendered.

### User Story 7 — App works offline after first load (Priority: P2)

After a successful first load the app loads, runs gaze inference, and speaks via TTS without a network connection.

**Acceptance Scenarios**:
1. **Given** the app has been loaded once with network, **When** the laptop is offline and the user opens the installed PWA, **Then** the app loads and Home is fully functional.
2. **Given** the user is mid-session, **When** the network drops, **Then** there is no visible degradation.

### Edge Cases

- **Camera permission denied**: a carer-aimed banner explains and offers a retry button. Grid renders but does not respond.
- **Face not in frame**: after `2 s` of no detected face, the camera-status banner shows. After 30 s, the dwell selector resets.
- **Multiple faces**: only the largest face is tracked.
- **Tab backgrounded**: the per-frame loop pauses (`document.visibilityState === 'hidden'`) and resumes on focus.
- **Speech synthesis voices not loaded yet**: the first `speak` call queues; voice list is populated via the `voiceschanged` event.
- **Window resized during use**: cell rects are re-measured on resize and on grid re-render.
- **User dwells on the boundary between two cells**: the selector requires the gaze point to be inside one cell rect (with a small jitter tolerance) for the entire dwell window; ambiguous cases reset to none.
- **First-load no-network**: onboarding requires the model file; we surface a "downloading model" state and refuse to enter Home until the model is cached.

## Requirements

### Functional

1. The app loads a vocabulary YAML from `public/configs/` (default `toddler.yaml`) and renders its `items` as a grid of cells.
2. Each cell shows the item's `icon` (emoji) and `text`.
3. Gaze inference uses `@mediapipe/tasks-vision` FaceLandmarker. Iris landmarks → normalised point → calibrated → screen-mapped → smoothed via One-Euro filter → stored in `gazeStore`.
4. The dwell selector hit-tests the smoothed gaze against cell rects. Continuous time inside the same cell (with `jitterTolerancePx` jitter and `exitGraceMs` exit grace) accumulates progress 0..1. On reaching 1 it fires a single selection event and locks for `cooldownMs`.
5. Selection of a `word` or `phrase` cell calls `tts.speak(item.text)` AND `sentenceStore.append(item.text)`.
6. Selection of a `category` cell pushes its child set onto a navigation stack and re-renders. Selection of the synthetic Back cell pops the stack.
7. The sentence bar shows a scrollable list of selected words and two large dwell-selectable cells: "🔊 Speak" (calls `sentenceStore.speakAll()`) and "🧹 Clear" (calls `sentenceStore.clear()`).
8. Settings, Onboarding, and Calibration are reachable only via the Carer Lock gesture or routes; not by the child's gaze.
9. All carer settings persist via `idb-keyval`.
10. The MediaPipe model file and all `public/configs/*.yaml` are precached by the service worker.
11. The app installs as a PWA via Chrome/Edge's address-bar prompt.

### Non-functional

- Gaze pipeline ≥ 25 FPS on a 2020-era laptop.
- App shell ≤ 250 KB gzipped (excluding model file).
- No network calls beyond app-shell + model on first load. CI test asserts this against a fetch spy.
- Lighthouse: ≥ 90 on Performance, Accessibility, Best Practices, PWA.
- All gaze, calibration, and dwell logic testable without a camera.

### Configuration parameters (defaults)

- `dwellMs`: 800 (range 400–1500)
- `cooldownMs`: 600
- `exitGraceMs`: 150
- `jitterTolerancePx`: 24
- `gridSize`: 2×3 (options: 2×2, 2×3, 3×3, 3×4)
- `showGazeCursor`: false
- `voiceId`: first English voice from `speechSynthesis.getVoices()`

## Out of Scope (deferred to later specs)

- Vocabulary editor UI. The MVP edits YAML in `public/configs/`.
- Multi-profile UI. Single profile in MVP; multiple vocab files cover most use.
- Word prediction.
- Non-English voices beyond what Web Speech ships.
- Carer dashboard, usage stats, or analytics of any kind.
- Tablet, phone, or non-laptop form factors.

## Success Criteria

- A non-verbal child sits at a laptop, looks at the screen, and selects words. The carer hears the words and watches the sentence build. After five minutes the carer says "this works."
- Lighthouse PWA audit ≥ 90 on every category.
- `npm run typecheck && npm run lint && npm run test && npm run test:e2e` all green in CI.
