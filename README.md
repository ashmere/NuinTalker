# NuinTalker

<p align="center">
  <img src="public/logo.png" alt="NuinTalker" width="160" />
</p>

> **Nuin** (Ash Tree) — Symbol of Communication in Ogham

NuinTalker is an offline AAC (Augmentative and Alternative Communication) web app for children with severe communication and cognitive disabilities. It runs in the browser on a laptop with a central built-in webcam. The child selects vocabulary by **looking at a cell and dwelling on it** — no clicks, no taps, no blinks.

## Privacy

All face landmarking, gaze inference, dwell timing, text-to-speech, and persistence happen in the browser on your device. No video, audio, transcript, gaze trace, or usage event leaves the device. No analytics. No accounts. The MediaPipe model and the app shell are the only things downloaded — once, then cached for offline use.

## Status

This is a from-scratch web rewrite of the original Flutter/Dart tablet app. The Dart implementation is preserved at the [`v0-dart-archive`](https://github.com/ashmere/NuinTalker/tree/v0-dart-archive) tag and the [`archive/dart`](https://github.com/ashmere/NuinTalker/tree/archive/dart) branch. Active development of the web app starts here.

The first feature spec, [`specs/001-eye-dwell-mvp`](specs/001-eye-dwell-mvp/spec.md), defines the v0.1.0 MVP.

## Browser support

- **Chrome / Edge** — first-class. Best Web Speech voices, MediaPipe performance, and PWA install prompt.
- **Firefox** — best-effort.
- **Safari** — currently unsupported. Web Speech voice quality and `getUserMedia` constraints aren't there yet.

## Development

Requires Node.js 20+ and npm.

```bash
npm install
npm run dev          # local dev server
npm run typecheck    # TypeScript strict
npm run lint         # ESLint
npm run test         # Vitest unit suites
npm run test:e2e     # Playwright (run test:e2e:install first)
npm run build        # production build
npm run preview      # serve dist/
```

The development workflow uses [GitHub Spec Kit](https://github.com/github/spec-kit). Every non-trivial change starts with `/speckit-specify`. See [`CLAUDE.md`](CLAUDE.md) and [`.specify/memory/constitution.md`](.specify/memory/constitution.md) for the rules of the road.

## Architecture

- High-level: [`docs/architecture.md`](docs/architecture.md)
- Decisions: [`docs/adr/`](docs/adr/)
- Vocabulary schema: [`docs/VOCABULARY_GUIDE.md`](docs/VOCABULARY_GUIDE.md)
- Target-user pedagogy: [`docs/TODDLER_AAC_DESIGN.md`](docs/TODDLER_AAC_DESIGN.md)

Tech stack: Vite + React + TypeScript (strict), Zustand, Tailwind v4, MediaPipe Tasks for Web, Web Speech API, idb-keyval, vite-plugin-pwa.

## Vocabulary

Three vocabulary files ship by default in [`public/configs/`](public/configs/):

- `toddler.yaml` — research-backed core vocabulary for toddlers.
- `default.yaml` — minimal starter set.
- `categories.yaml` — example of nested categories.

You can edit these directly or add your own. See [`docs/VOCABULARY_GUIDE.md`](docs/VOCABULARY_GUIDE.md).

### Importing Open Board Format (OBF / OBZ)

NuinTalker imports boards in the [Open Board Format](https://www.openboardformat.org/) — the AAC industry standard for sharing vocabulary between apps. From **Settings → Imported boards**, select a `.obf` or `.obz` file and the app will load its vocabulary, images, and grid.

Sample boards:

- [PrAACtical AAC core samples](https://praacticalaac.org/praactical/core-samples/)
- [OpenAAC](https://www.openaac.org/) public board catalogue
- CoughDrop public sets

Caveats:

- **Offline-only**: imported boards must use embedded image assets (data URLs in OBF, or files inside the OBZ ZIP). Boards that reference external image URLs won't display those images when offline.
- **Audio is ignored**: NuinTalker uses Web Speech for TTS, not pre-recorded audio. OBF `sounds[]` entries are skipped.
- **Multi-board navigation** (`load_board` links) is parsed but linked boards aren't yet auto-loaded on category dwell-select. Each imported `.obz` board is currently selectable as its own vocabulary in Settings.

## Licence

Apache-2.0. See [`LICENSE`](LICENSE).
