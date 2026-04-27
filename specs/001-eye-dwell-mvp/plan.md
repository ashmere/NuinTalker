# Implementation Plan: Eye-Dwell MVP

**Spec**: [spec.md](spec.md)
**Branch**: `001-eye-dwell-mvp`
**Created**: 2026-04-26

## Strategy

Bottom-up TDD. Layer ordering:

1. **Types** — pure type definitions, no runtime.
2. **Pure services** — config loader, One-Euro filter, gaze math, calibration math, dwell selector, TTS wrapper. Each has a co-located Vitest suite written before the implementation.
3. **I/O wrappers** — `faceLandmarker.ts` (MediaPipe lifecycle), `persistence.ts` (idb-keyval). These are tested with mocks where practical and verified by manual on-laptop runs where not.
4. **Stores** — Zustand stores (`gazeStore`, `sentenceStore`, `settingsStore`, `profileStore`). Tests cover state transitions.
5. **Components** — `AacCell`, `AacGrid`, `SentenceBar`, `GazeCursor`, `CalibrationOverlay`, `CarerLock`, `CameraStatusBanner`. Tested with `@testing-library/react`.
6. **Screens** — `Home`, `Settings`, `Calibration`, `Onboarding`. `Home` owns the per-frame loop.
7. **Routes & guards** — `react-router-dom` with profile-exists / model-loaded guards.
8. **PWA & install** — `vite-plugin-pwa` config finalised; manual install verification.
9. **E2E** — Playwright with stubbed gaze source.
10. **CI** — GitHub Actions running typecheck, lint, vitest, playwright.
11. **Manual on-laptop validation** — Lighthouse audit and 5-minute child-style session.

## Impacted files (target tree)

```
src/
├── types/
│   ├── aac.ts
│   ├── gaze.ts
│   └── calibration.ts
├── services/
│   ├── configLoader.ts            + .test.ts
│   ├── tts.ts                     + .test.ts
│   ├── oneEuroFilter.ts           + .test.ts
│   ├── gazePipeline.ts            + .test.ts
│   ├── calibration.ts             + .test.ts
│   ├── dwellSelector.ts           + .test.ts
│   ├── faceLandmarker.ts          (manual + minimal mock test)
│   └── persistence.ts             + .test.ts
├── stores/
│   ├── gazeStore.ts               + .test.ts
│   ├── sentenceStore.ts           + .test.ts
│   ├── settingsStore.ts           + .test.ts
│   └── profileStore.ts            + .test.ts
├── components/
│   ├── AacCell.tsx                + .test.tsx
│   ├── AacGrid.tsx                + .test.tsx
│   ├── SentenceBar.tsx            + .test.tsx
│   ├── GazeCursor.tsx             + .test.tsx
│   ├── CalibrationOverlay.tsx
│   ├── CarerLock.tsx              + .test.tsx
│   └── CameraStatusBanner.tsx     + .test.tsx
├── screens/
│   ├── Home.tsx
│   ├── Settings.tsx
│   ├── Calibration.tsx            + .test.tsx
│   └── Onboarding.tsx
├── routes.tsx
└── App.tsx                        (replaces scaffold placeholder)

public/
└── models/face_landmarker.task    (downloaded once, cached by SW)

tests/e2e/
└── dwell-to-speak.spec.ts

.github/workflows/
└── ci.yml
```

## Key external resources

- MediaPipe FaceLandmarker model file: `https://storage.googleapis.com/mediapipe-models/face_landmarker/face_landmarker/float16/latest/face_landmarker.task`. We download it once at build-time into `public/models/` so the SW can precache it without a runtime fetch on first load.
- Web Speech API: built into Chrome/Edge. We do not bundle a TTS engine.

## Risks and mitigations

| Risk | Likelihood | Mitigation |
|---|---|---|
| MediaPipe model file too large for default Workbox precache (4 MB limit) | Medium | We've raised `maximumFileSizeToCacheInBytes` to 16 MB in `vite.config.ts`. |
| First load on a slow connection feels broken | Medium | Onboarding shows a "downloading model" state; refuse to enter Home until the model is in IndexedDB or the Cache Storage. |
| Web Speech voices not loaded synchronously on Chrome | High | Use `voiceschanged` event; queue first speak if voices empty; pick first English voice as default. |
| Gaze drift after head movement | High | One-Euro filter + 9-point affine calibration; carer can re-calibrate from Settings. |
| Carer-lock gesture is awkward enough to also frustrate the carer | Medium | Provide `Ctrl+,` keyboard shortcut as a parallel path. |
| `vite-plugin-pwa` advisories (workbox-build → serialize-javascript) | Low | Build-time only; not in runtime bundle. Track upstream for fix. |

## Out of scope (per spec)

- Vocabulary editor UI, multi-profile UI, word prediction, analytics, non-English voices, tablet/phone support.

## Constitution alignment

- I (spec-driven): this plan exists; tasks come next.
- II (child UX effortless, carer awkward): dwell-only for child; mouse/keyboard plus carer-lock for carer.
- III (privacy on-device): no network beyond first-load assets; CI guard via fetch spy in e2e.
- IV (tests own pipeline): every service has a test; gaze pipeline tested without camera.
- V (strict TS, pure services): tsconfig already strict + `noUncheckedIndexedAccess`; services are pure where possible.
- VI (no flashing): dwell ring fills smoothly; no rapid colour cycling.
- VII (offline-first): PWA precaches app shell + model + configs.
