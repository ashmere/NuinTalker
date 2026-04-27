# Tasks: Eye-Dwell MVP

**Spec**: [spec.md](spec.md)
**Plan**: [plan.md](plan.md)
**Created**: 2026-04-26

Bottom-up TDD. Each task lists the files it touches and how to verify before moving on. Don't start a task until the previous task's verification passes.

## T01 — Type foundation
- **Files**: `src/types/aac.ts`, `src/types/gaze.ts`, `src/types/calibration.ts`
- **Defines**: `AacItem`, `AacConfig`, `GazePoint`, `NormalizedPoint`, `CalibrationSample`, `CalibrationData`, `Viewport`.
- **Verify**: `npm run typecheck` clean.

## T02 — Config loader
- **Files**: `src/services/configLoader.ts` + `.test.ts`
- **Exports**: `parseConfig(yaml: string): AacConfig`, `loadConfigFromUrl(url: string): Promise<AacConfig>`
- **Tests**: parses each of the three real vocab YAMLs from `public/configs/`, validates hierarchy, throws on invalid schema, preserves emoji icons.
- **Verify**: `npm run test src/services/configLoader.test.ts` green.

## T03 — TTS service
- **Files**: `src/services/tts.ts` + `.test.ts`
- **Exports**: `speak(text, voiceId?)`, `cancel()`, `listVoices(): SpeechSynthesisVoice[]`, `onVoicesChanged(cb)`, `getDefaultEnglishVoice()`
- **Tests**: mock `window.speechSynthesis`; assert utterance text + chosen voice; `cancel()` clears queue; `voiceschanged` callback fires.
- **Verify**: unit tests green.

## T04 — One-Euro filter (pure)
- **Files**: `src/services/oneEuroFilter.ts` + `.test.ts`
- **Exports**: `createOneEuro({ minCutoff, beta, dCutoff })` returning `{ filter(value, timestamp) }` per axis. A `filter2d({x,y}, ts)` helper.
- **Tests**: stable input → stable output; jitter input → variance reduction within bound; ramp input → low lag.
- **Verify**: unit tests green.

## T05 — Gaze pipeline (pure)
- **Files**: `src/services/gazePipeline.ts` + `.test.ts`
- **Exports**: `irisToNormalized(landmarks): NormalizedPoint`, `normalizedToScreen(p, viewport, calibration?): GazePoint`
- **Tests**: known landmark fixtures → expected normalised points; identity calibration is a no-op; out-of-viewport gaze is clamped before storage.
- **Verify**: unit tests green.

## T06 — Calibration math (pure)
- **Files**: `src/services/calibration.ts` + `.test.ts`
- **Exports**: `fitAffine(samples: CalibrationSample[]): CalibrationData` (least-squares 2D affine), `applyCalibration(p, data): NormalizedPoint`, `identityCalibration(): CalibrationData`
- **Tests**: given 9 sample pairs on a known affine, recover within `1e-6`; apply round-trips; identity passes through.
- **Verify**: unit tests green.

## T07 — Dwell selector (pure)
- **Files**: `src/services/dwellSelector.ts` + `.test.ts`
- **Exports**: `createDwellSelector({ dwellMs, jitterTolerancePx, exitGraceMs, cooldownMs })` returning `{ update(now, gaze, cellRects): { activeId, progress, fired }, reset() }`
- **Tests**: clean dwell fires once; brief exit < graceMs doesn't reset; long exit resets; cooldown prevents double-fire; jitter inside tolerance is treated as inside.
- **Verify**: unit tests green.

## T08 — Persistence layer
- **Files**: `src/services/persistence.ts` + `.test.ts`
- **Exports**: typed wrappers `getSettings/setSettings`, `getSentenceDraft/setSentenceDraft`, `getCalibration/setCalibration`, `getActiveProfile/setActiveProfile`, `clearAll()`
- **Tests**: `fake-indexeddb` round-trips for each key; missing-key returns sensible default; `clearAll` empties the store.
- **Verify**: unit tests green.

## T09 — Zustand stores
- **Files**: `src/stores/gazeStore.ts`, `sentenceStore.ts`, `settingsStore.ts`, `profileStore.ts` + `.test.ts` per store.
- **gazeStore**: `{ raw, smoothed, currentTargetId, faceLostMs, setRaw(), setSmoothed(), setTarget(), markFaceSeen(), markFaceLost(dt) }`
- **sentenceStore**: `{ words, append(w), clear(), speakAll() }` (calls `tts.speak`)
- **settingsStore**: hydrates from `persistence.getSettings()`; writes through on every mutation; `{ dwellMs, cooldownMs, exitGraceMs, jitterTolerancePx, gridSize, vocabFile, voiceId, cameraDeviceId, showGazeCursor }`
- **profileStore**: `{ active, profiles, setActive(id), createProfile(p) }`
- **Tests**: state transitions, persistence side-effects mocked.
- **Verify**: unit tests green.

## T10 — MediaPipe FaceLandmarker wrapper
- **Files**: `src/services/faceLandmarker.ts`
- **Exports**: `initFaceLandmarker(): Promise<FaceLandmarker>`, `detectForVideo(fl, video, ts): FaceLandmarkerResult`, `dispose(fl)`
- **Behaviour**: lazy-loads `face_landmarker.task` from `/models/`. Configures `outputFaceBlendshapes: false`, `numFaces: 1`, `runningMode: 'VIDEO'`.
- **Verify**: a hand-built dev page `/__dev/landmarks` (DEV only) opens the camera and logs landmark count per frame; ≥ 25 FPS on a 2020-era laptop.

## T11 — AacCell component
- **Files**: `src/components/AacCell.tsx` + `.test.tsx`
- **Props**: `{ item, progress, isActive, onClick? }`
- **Visuals**: emoji ≥ 96 px, label ≥ 32 px, SVG ring driven by `progress`. Tailwind sizing min 220×220.
- **Tests**: snapshot at progress=0/0.5/1; `onClick` fires; `isActive` adds outline class; respects reduced-motion.
- **Verify**: unit tests green.

## T12 — AacGrid component
- **Files**: `src/components/AacGrid.tsx` + `.test.tsx`
- **Props**: `{ config, navStack, onNavigate, onSelect, dwellState }`
- **Renders**: grid of `AacCell` for the current node; injects "Back" cell when `navStack.length > 0`.
- **Hit-testing**: exposes per-cell `ref`s; consumer reads `getBoundingClientRect()` on a debounced layout pass.
- **Tests**: rendering for root and nested; back-cell present only when nested; click-fallback navigates.
- **Verify**: unit tests green.

## T13 — SentenceBar component
- **Files**: `src/components/SentenceBar.tsx` + `.test.tsx`
- **Props**: `{ words, onSpeakAll, onClear, dwellState }`
- **Renders**: word chips, plus two dwell-selectable cells "🔊 Speak" and "🧹 Clear".
- **Verify**: unit tests green.

## T14 — GazeCursor component
- **Files**: `src/components/GazeCursor.tsx` + `.test.tsx`
- **Behaviour**: absolute-positioned dot following `gazeStore.smoothed`; rendered only when `settings.showGazeCursor`.
- **Verify**: rendered position matches store; toggling setting hides/shows.

## T15 — CalibrationOverlay screen
- **Files**: `src/screens/Calibration.tsx` + `.test.tsx`, plus `src/components/CalibrationOverlay.tsx` if useful.
- **Flow**: 9 points (corners, edges, centre) shown sequentially; per point, collect ~30 samples once gaze is settled (variance threshold for 500 ms); fit affine via `calibration.fitAffine`; persist; route back.
- **Skip**: "Skip for now" stores identity transform.
- **Tests**: state-machine progression with synthetic samples; persistence call asserted.
- **Verify**: unit tests green; manual: gaze cursor aligns better post-calibration.

## T16 — CameraStatusBanner component
- **Files**: `src/components/CameraStatusBanner.tsx` + `.test.tsx`
- **Behaviour**: hidden when `gazeStore.faceLostMs < 2000`; shows carer-aimed banner otherwise. Never blocks the grid.
- **Verify**: unit tests green.

## T17 — CarerLock wrapper
- **Files**: `src/components/CarerLock.tsx` + `.test.tsx`
- **Behaviour**: detects 4-corner long-press sequence (each corner held 400 ms within a 3 s window) OR `Ctrl+,`; emits `onUnlock()`. Visible cells must not respond to corner-touches.
- **Tests**: simulated touch sequence triggers; partial sequence does not; keyboard shortcut works; out-of-order corners do not.
- **Verify**: unit tests green.

## T18 — Settings screen
- **Files**: `src/screens/Settings.tsx`
- **Renders**: mouse/keyboard form: dwell ms slider 400–1500, grid size select, camera device select (`enumerateDevices`), vocabulary file picker (lists `public/configs/*.yaml`), voice select (from `tts.listVoices()`), show-gaze-cursor toggle, "Re-calibrate", "Reset to defaults".
- **Persistence**: every change writes through `settingsStore` → `persistence`.
- **Verify**: changing dwell ms reflects in next selection cycle (manual); vocab change reloads grid.

## T19 — Onboarding screen
- **Files**: `src/screens/Onboarding.tsx`
- **Flow**: when `profileStore.active === null`: welcome → camera permission prompt → vocab pick → "Calibrate now or later?" → "Hand to child".
- **Verify**: fresh-storage launch routes to Onboarding; second launch goes to Home.

## T20 — Home screen wiring
- **Files**: `src/screens/Home.tsx`
- **Owns**: `requestAnimationFrame` loop calling `faceLandmarker.detectForVideo` → `irisToNormalized` → `applyCalibration` → `normalizedToScreen` → `oneEuroFilter.filter2d` → `gazeStore.setSmoothed` → cell-rect hit-test → `dwellSelector.update` → on selection: `tts.speak` + `sentenceStore.append` + (if category) navigate.
- **Lifecycle**: starts camera on mount, stops on unmount; pauses when tab hidden.
- **Test injection**: when `import.meta.env.MODE === 'test'`, expose `window.__nuintalker_pushGaze(x, y)` that bypasses MediaPipe and sets `gazeStore.smoothed` directly.
- **Verify**: manual on real laptop — gaze cursor tracks, dwell ring fills, speech fires, sentence bar updates, category navigation works, tab-hide pauses loop.

## T21 — Routes + PWA finalisation
- **Files**: `src/routes.tsx`, `src/App.tsx`, `vite.config.ts` (PWA section), generated `manifest.webmanifest`.
- **Routes**: `/` (Home, guarded by profile-exists), `/onboarding`, `/settings` (CarerLock-guarded), `/calibration`.
- **PWA**: precache app shell + `models/face_landmarker.task` + `public/configs/*.yaml`; `display: 'standalone'`; theme `#2C5F6F`; maskable icons.
- **Verify**: Chrome shows install prompt on production build; installed app runs standalone; `dist` reload with DevTools offline still serves Home.

## T22 — E2E: dwell-to-speak
- **Files**: `tests/e2e/dwell-to-speak.spec.ts`
- **Test**: load app with stubbed profile + identity calibration; push gaze sequence over the "More" cell for `dwellMs + 100`; assert `speechSynthesis.speak` was called with `"More"` and the sentence bar contains `"More"`.
- **Verify**: `npm run test:e2e` green headless.

## T23 — CI workflow
- **Files**: `.github/workflows/ci.yml`
- **Steps**: checkout → setup Node 20 → `npm ci` → `npm run typecheck` → `npm run lint` → `npm run test` → `npx playwright install --with-deps chromium` → `npm run build` → `npm run test:e2e`.
- **Verify**: push branch; CI is green.

## T24 — Production build & on-laptop validation
- **Steps**:
  1. `npm run build && npx serve dist`.
  2. Open in Chrome on the actual target laptop. Run onboarding → calibration → 5-minute child-style usage session.
  3. Run Lighthouse PWA audit. Target ≥ 90 on Performance, Accessibility, Best Practices, PWA.
  4. Install via address-bar prompt; relaunch; toggle Wi-Fi off; confirm app loads and works.
- **Verify**: all four boxes green; note any Lighthouse remediations as new tasks.

## T25 — v0.1.0 tag
- **Steps**: tag `v0.1.0`, push, write release notes referencing this spec, deploy (GitHub Pages via `actions/deploy-pages` is the default — confirm with user before wiring).
- **Verify**: public URL serves the PWA and is installable.
