# ADR 0002 — MediaPipe Tasks for Web for face landmarks

- Status: Accepted
- Date: 2026-04-26

## Context

NuinTalker needs per-frame iris position to derive a gaze point. Three browser-side options were considered:

| Library | Model size | Iris support | Calibration | Maintenance |
|---|---|---|---|---|
| `@mediapipe/tasks-vision` (FaceLandmarker) | ~3 MB `.task` | 478 landmarks + iris | n/a (we do affine ourselves) | Google, active |
| WebGazer.js | ~1 MB | No (uses click-based mapping) | Built-in click calibration | Brown HCI lab, intermittent |
| TensorFlow.js Face Landmarks Detection | ~3 MB | Yes (wraps the same MediaPipe model) | n/a | Google, active but TF.js indirection |

## Decision

Use `@mediapipe/tasks-vision` FaceLandmarker directly.

## Consequences

**Wins:**
- Highest iris-tracking accuracy of the three, and the same engine the previous Dart implementation used — so gaze-pipeline insights port over.
- Apache-2.0 licensed. No tracker, no analytics.
- WASM + WebGL2 backed; runs at 30+ FPS on a 2020-era laptop.
- Our calibration (9-point affine) and smoothing (One-Euro) live in our own pure modules under `src/services/`, so they're testable in isolation and we own them.

**Losses (accepted):**
- 3 MB model file to precache. Mitigated by `vite-plugin-pwa` runtime cache (`CacheFirst` for `.task`/`.wasm`).
- Cold init takes ~1–2 s on first run. Subsequent runs hit the cache.

## Alternatives considered

- **WebGazer.js.** Rejected — accuracy is "webcam-grade", not good enough to discriminate cells in a 2×3 grid reliably, and click-based calibration assumes a cooperative click source we don't have for our user.
- **TensorFlow.js Face Landmarks Detection.** Rejected — wraps the same model with extra TF.js framework overhead and bundle size.
- **A custom-trained gaze-regression model.** Rejected — out of scope for the MVP. Reconsider if calibration plus iris-centre mapping turns out to need post-processing.
