# NuinTalker — Agent Operating Guide

This file is loaded into Claude Code's context for every session in this repo. Read it carefully and follow it.

## What this project is

NuinTalker is an offline AAC (Augmentative and Alternative Communication) web app for children with severe communication and cognitive disabilities (functional skills below ~5 years). It runs on a laptop with a central built-in webcam. The child selects vocabulary by **looking at a cell and dwelling on it** — no clicks, no taps, no blinks, no other gestures.

The brand: "Nuin (Ash Tree) — Symbol of Communication in Ogham". Primary colour `#2C5F6F`. Icons are emoji throughout.

## The hard rule: spec-driven flow

For any new feature, modification, or non-trivial change:

1. `/speckit-specify` → draft `specs/NNN-name/spec.md` with acceptance criteria and out-of-scope.
2. `/speckit-plan` → drafts an implementation plan, lists impacted files and tests.
3. `/speckit-tasks` → ordered, verifiable tasks.
4. Wait for human approval of the spec before writing feature code.
5. `/speckit-implement` to execute, **TDD bottom-up**: types → pure services with tests → stores → components → screens → wiring → e2e.

"Trivial" exception: typo fixes, automated dependency bumps, one-line bug fixes whose root cause is documented in the commit. Everything else gets a spec.

The non-negotiables live in `.specify/memory/constitution.md`. Read it before changing anything in `src/services/` or any user-visible behaviour.

## Architecture map

- High-level overview: `docs/architecture.md`
- Decisions: `docs/adr/*.md`
- Vocab schema: `docs/VOCABULARY_GUIDE.md`
- Target-user pedagogy: `docs/TODDLER_AAC_DESIGN.md` (load-bearing — do not paraphrase)

```
src/
├── main.tsx
├── App.tsx
├── routes.tsx
├── components/   # Dumb UI: AacGrid, AacCell, SentenceBar, GazeCursor, CalibrationOverlay, CarerLock, CameraStatusBanner
├── screens/      # Home, Settings, Calibration, Onboarding
├── stores/       # Zustand: gazeStore, sentenceStore, settingsStore, profileStore
├── services/     # Pure-where-possible: faceLandmarker, gazePipeline, oneEuroFilter, calibration, dwellSelector, tts, configLoader, persistence
├── types/        # aac, gaze, calibration
├── styles/       # Tailwind entry
└── tests/        # Unit (Vitest) + setup
public/
├── configs/*.yaml   # Vocabulary, shipped as static assets
├── icons/           # PWA icons
├── models/          # MediaPipe .task files (precached by SW)
└── logo.png, favicon.png
specs/             # /speckit-specify output, one dir per feature
.specify/          # Spec Kit templates and constitution
docs/adr/          # Architecture decision records
tests/e2e/         # Playwright
.github/workflows/ # CI
```

## Tech stack (fixed)

- **Build:** Vite 7
- **UI:** React 19 + TypeScript 6 (strict + `noUncheckedIndexedAccess`)
- **State:** Zustand
- **Styling:** Tailwind v4 (CSS-first config in `src/styles/index.css`)
- **Vision:** `@mediapipe/tasks-vision` FaceLandmarker (478 landmarks + iris)
- **TTS:** Web Speech API (`speechSynthesis`)
- **Storage:** `idb-keyval` over IndexedDB
- **PWA:** `vite-plugin-pwa` with Workbox
- **YAML:** `js-yaml`
- **Routing:** `react-router-dom` v7
- **Testing:** Vitest (unit), Playwright (e2e), `@testing-library/react`, `fake-indexeddb`
- **Lint/format:** ESLint (typescript-eslint + eslint-plugin-react-hooks + react-refresh) + Prettier (with `eslint-config-prettier`)

**No new core dependencies without an ADR in `docs/adr/`.**

## Coding standards

- Strict TS. `any` requires a comment justifying it.
- Imports use the `@/` alias (`import { foo } from '@/services/foo'`).
- Type-only imports use `import type { X } from '...'` (enforced via ESLint `consistent-type-imports`).
- Services in `src/services/` are pure where possible. I/O (camera, IndexedDB, TTS, fetch) is isolated and clearly named.
- Components are dumb. State belongs in Zustand stores, not component state, except for transient local UI state (e.g. focus, hover-for-mouse-fallback).
- No comments that re-state the code. Comments capture *why*, not *what*.

## Testing rules

- Every module in `src/services/` has a co-located `*.test.ts`. CI fails if a service module has no test.
- Gaze pipeline, calibration math, dwell selector, and config loader MUST be testable without a camera. Inject synthetic landmark/gaze streams.
- Playwright covers the dwell-to-speak golden path. Use `window.__nuintalker_pushGaze(x, y)` (exposed only in test mode) to bypass MediaPipe.
- Run `npm run typecheck && npm run lint && npm run test` before claiming any task complete.

## UX rules for the target user (these are load-bearing)

1. The dwell ring is the only feedback while a child is looking at a cell. No hover sounds while it fills. A single soft confirmation tone plays *only* on completion.
2. Default dwell time **800 ms**, configurable 400–1500 ms in carer settings.
3. Default grid **2×3**. Larger sparser grids beat dense ones for low-precision gaze. Carer can opt up.
4. Cells are large and high-contrast: minimum 220×220 logical px, emoji ≥ 96 px, label text ≥ 32 px.
5. No hidden affordances. Every child-facing action is a visible cell.
6. Carer-only escapes (Settings, Exit, vocabulary swap) require a deliberate gesture: 4-corner long-press in sequence within 3 s, OR `Ctrl+,`.
7. TTS speaks immediately on selection AND appends to the sentence bar. Both feedback channels.
8. "Speak all" the sentence only fires when the carer/child gaze-selects the speak cell.
9. Camera failure is silent to the child. A small banner shows the carer; the grid stays drawn.
10. No flashing, no fast animations, no rapid colour cycling. Photosensitivity safety.

## Privacy posture (in writing)

All face landmarking, gaze inference, dwell timing, TTS, and persistence happen in the browser on the user's device. No network calls beyond the initial app/model download. No analytics. No error reporting. No accounts. The README and the in-app About panel state this. **Do not introduce code that violates this without an ADR and explicit human approval.**

## Performance budget

- Gaze pipeline: 25+ FPS on a 2020-era laptop.
- App shell: < 250 KB gzipped.
- Cold MediaPipe init: < 2 s first run, < 200 ms cached.
- Lighthouse: ≥ 90 on Performance, Accessibility, Best Practices, PWA.

## Branding

- Name: **NuinTalker** (one word, capital N and T).
- Tagline: "Nuin (Ash Tree) — Symbol of Communication in Ogham".
- Primary colour: `#2C5F6F`. App background: `#0E2A30`. Foreground: `#F3F7F8`.
- Icons in vocabulary cells are emoji. No icon fonts, no SVG icon library.

## What to do when you find drift

If you find code that conflicts with this guide or the constitution, surface it in the PR description and prefer fixing it in the same change set when the diff is small. If the conflict is larger, write an ADR proposing the change before touching the code.
