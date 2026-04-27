# NuinTalker Constitution

NuinTalker is an AAC (Augmentative and Alternative Communication) web app for children with severe communication and cognitive disabilities (functional skills below ~5 years), running on a laptop with a central built-in webcam, driven entirely by where the child looks.

These principles override stylistic preferences. Reviewers and agents should reject changes that conflict with the constitution.

## Core Principles

### I. Spec-driven, never speculative
Every non-trivial change starts with `/speckit-specify` to draft `specs/NNN-name/spec.md`, then `/speckit-plan`, then `/speckit-tasks`. No feature code is written until the spec is approved by a human. The spec lives in the repo. "Trivial" means: typo fixes, dependency bumps from automated tooling, and one-line bug fixes whose root cause is documented in the commit. Everything else gets a spec.

### II. The child's experience is the only one that gets to be effortless
- The carer's UX (settings, calibration, vocabulary edit, profile) is allowed to be manual, mouse/keyboard, even awkward.
- The child's UX must be: every action visible as a cell, dwell as the only selector, no hidden menus, no swipes, no fast animations, no flashing, no surprise modal popups.
- Carer-only escapes (Settings, Exit) are intentionally awkward (4-corner long-press OR `Ctrl+,`) so the child cannot accidentally trigger them.

### III. Privacy is on-device or it doesn't ship
All face/gaze inference happens in the browser. No video, audio, transcript, gaze trace, or usage event leaves the device. No analytics, no error reporting, no accounts. The model file and the app shell are the only things downloaded — once, then cached. The README and the in-app About panel state this in writing.

### IV. Tests own the tracking pipeline (NON-NEGOTIABLE)
Every module under `src/services/` has a Vitest suite. The gaze pipeline (iris → screen, smoothing, calibration affine, dwell selector) MUST be testable without a camera by injecting fake landmark/gaze streams. A feature is not "done" until a synthetic test case exercises it. Playwright covers the dwell-to-speak golden path with a stubbed gaze source. Coverage is a side-effect of TDD, not a target on its own.

### V. Strict typing and pure-where-possible services
TypeScript `strict` + `noUncheckedIndexedAccess` are non-negotiable. `any` requires a comment justifying it. Services in `src/services/` are pure functions where the underlying API allows; I/O (camera, IndexedDB, TTS) is isolated to clearly-named wrappers. Components are dumb: state lives in Zustand stores, not in components.

### VI. No hidden affordances, no flashing, no photosensitivity risks
No animation faster than 5 Hz. No saturated red/white flashing. Reduced-motion respected. No autoplaying audio other than TTS triggered by a user dwell-selection. Selection feedback is the dwell ring filling and a single soft confirmation tone — nothing while filling.

### VII. Offline-first
The app works fully offline after the first load. The MediaPipe model and all vocabulary YAMLs are precached by the service worker. A network outage during use is invisible to the user.

## Technology Constraints

- Runtime: Vite 7 + React 19 + TypeScript 6 (strict), Zustand for state, Tailwind v4, MediaPipe Tasks for Web (`@mediapipe/tasks-vision`) for face landmarks, Web Speech API for TTS, `idb-keyval` over IndexedDB for persistence, `vite-plugin-pwa` for offline + install.
- New core dependencies require an ADR in `docs/adr/`.
- Browser support: Chrome and Edge are first-class (best Web Speech voices, MediaPipe perf, install prompt). Firefox is best-effort. Safari is unsupported until Web Speech voice quality and `getUserMedia` constraints catch up.
- Performance budget: 25+ FPS gaze pipeline on a 2020-era laptop, app shell < 250 KB gzipped, cold MediaPipe init < 2 s on first run, < 200 ms after cache.

## Development Workflow

1. Open or pick up an issue, then `/speckit-specify` to draft the spec.
2. `/speckit-plan` to draft the implementation plan, including impacted services and tests.
3. `/speckit-tasks` to break the plan into ordered tasks.
4. Implement bottom-up: types → pure services (TDD) → stores → components → screens → wiring → e2e.
5. `npm run typecheck && npm run lint && npm run test` must pass before any PR.
6. Manual on-laptop check is required for any change that touches the camera, gaze pipeline, or visible UI.
7. Lighthouse PWA audit ≥ 90 on Performance, Accessibility, Best Practices, PWA before any release tag.

## Governance

This constitution is amended only by a PR that updates this file and links to a written rationale (ADR or PR description). Agents should refuse to ship changes that conflict with the constitution and surface the conflict in the PR description.

**Version**: 1.0.0 | **Ratified**: 2026-04-26 | **Last Amended**: 2026-04-26
