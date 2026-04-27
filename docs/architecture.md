# NuinTalker — Architecture overview

NuinTalker is a single-page React web app that turns a laptop's webcam into a gaze-driven AAC keyboard. All inference happens in the browser. The app is installable as a PWA and works fully offline after the first load.

## High-level dataflow

```
                          ┌────────────────────┐
                          │  getUserMedia()    │
                          │  <video> element   │
                          └─────────┬──────────┘
                                    │ frames
                                    ▼
                          ┌────────────────────┐
                          │ services/          │
                          │  faceLandmarker.ts │   MediaPipe Tasks for Web
                          │  (478 lm + iris)   │
                          └─────────┬──────────┘
                                    │ FaceLandmarkerResult
                                    ▼
            ┌───────────────────────┼───────────────────────┐
            │                       │                       │
   gazePipeline.irisToNormalized   ...                  (face lost?)
            │                                                │
            ▼                                                ▼
   calibration.applyCalibration                     gazeStore.markFaceLost()
            │
            ▼
   gazePipeline.normalizedToScreen
            │
            ▼
   gazePipeline.smooth (One-Euro)
            │
            ▼
   gazeStore.setSmoothed({x,y})
            │
            ▼
   dwellSelector.update(gaze, cellRects)  ──progress──▶  AacCell ring fills
            │
            └─on complete──▶  tts.speak(item.text)
                              sentenceStore.append(item.text)
                              (nav stack push if category)
```

## Module boundaries

- **`src/services/`** holds pure functions where possible. They take inputs and return outputs. Side-effecting wrappers (camera start/stop, MediaPipe lifecycle, IndexedDB I/O, `speechSynthesis`) are isolated and clearly labelled.
- **`src/stores/`** are Zustand stores. They are the only place mutable app state lives.
- **`src/components/`** are dumb. They read stores and render. They do not start cameras or call MediaPipe.
- **`src/screens/`** wire components and stores together for a route. `Home.tsx` owns the per-frame loop.
- **`src/types/`** holds shared types. No runtime code.

## Persistence

`idb-keyval` over IndexedDB. Keys:
- `nuintalker:settings` — carer settings (`SettingsState`).
- `nuintalker:sentenceDraft` — the current sentence-bar contents (so a sleep doesn't lose context).
- `nuintalker:calibration` — the fitted affine transform.
- `nuintalker:profile:active` — id of the active profile.

LocalStorage and cookies are not used. No cross-origin storage.

## Service worker / PWA

`vite-plugin-pwa` (Workbox) precaches the app shell, vocabulary YAMLs, and the MediaPipe `.task` model. The service worker registers with `autoUpdate`. After the first load, an offline reload is indistinguishable from an online one.

## Decisions

See `docs/adr/` for the *why* behind the major choices:

- [0001 — Web platform over Flutter/Dart](adr/0001-web-platform.md)
- [0002 — MediaPipe Tasks for Web](adr/0002-mediapipe-tasks-web.md)
- [0003 — Spec Kit workflow](adr/0003-spec-kit-workflow.md)
- [0004 — PWA, offline-first](adr/0004-pwa-offline-first.md)
