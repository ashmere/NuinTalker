# Implementation Plan: OBF / OBZ Vocabulary Import

**Spec**: [spec.md](spec.md)
**Branch**: `002-obf-import`
**Created**: 2026-04-27

## Strategy

Bottom-up TDD, mirroring the v0.1.0 MVP plan. Layer ordering:

1. **Types** — extend `AacConfig` and `AacItem` with the optional fields OBF needs (image asset references, board id, link-to-board metadata).
2. **Pure services** — `obfImporter.ts` (parse a single `.obf` JSON to `AacConfig`), `obzImporter.ts` (extract a `.obz` ZIP, resolve manifest, decode embedded images). Each has a Vitest suite using sample fixtures.
3. **Asset storage** — extend `persistence.ts` with `saveImportedBoard(id, board, assets)` / `getImportedBoard(id)` / `listImportedBoards()`.
4. **Settings UI** — new "Import board…" button in `Settings.tsx` opens a `<input type="file">`. New "Imported boards" section lists available boards with delete buttons.
5. **Vocabulary picker** — extend the Settings vocabulary `<select>` to include imported boards (`imported://<id>` URLs).
6. **Home loader** — extend `loadConfigFromUrl` (or wrap it) so it can also load `imported://...` URLs from IndexedDB.
7. **Asset rendering** — when an imported `AacItem` has an `image_id` instead of a `symbol`, the cell renders from a Blob URL pulled from IndexedDB.
8. **Tests** — Vitest unit suites for both importers + persistence; Playwright e2e that imports a stub `.obf` and asserts the grid renders.
9. **Manual on-laptop validation** — import the user's `PrAACtical Core - 36 words.obf` and confirm it works.

## New core dependency: a ZIP reader

`.obz` files are ZIPs; we need to extract them in the browser. Options:

| Library | Bundle size | API |
|---|---|---|
| **`fflate`** | ~12 kB gzipped | Function-based, supports streaming. **Recommended.** |
| `jszip` | ~30 kB gzipped | Class-based, easy to use, more features (writing, etc) we don't need. |

Recommendation: `fflate` — smallest, async-friendly, no features we don't need. **Requires an ADR per the constitution** (new core dependency); see `docs/decisions/0006-fflate-for-obz.md` (to be written before implementation starts).

## Impacted files (target tree)

```
src/
├── types/
│   └── aac.ts                    # extend AacItem with optional imageAssetId
├── services/
│   ├── obfImporter.ts            + .test.ts        # new
│   ├── obzImporter.ts            + .test.ts        # new (uses fflate)
│   ├── configLoader.ts           # extend to handle imported:// URLs
│   └── persistence.ts            + .test.ts updates # imported-boards keys
├── stores/
│   └── importedBoardsStore.ts    + .test.ts        # new (Zustand)
├── components/
│   └── AacCell.tsx               # also resolve imageAssetId → Blob URL
└── screens/
    └── Settings.tsx              # "Import board…" button + Imported boards list

specs/002-obf-import/
├── fixtures/
│   ├── praactical-core-36.obf    # the user's example, in spec.md only — NOT in repo without licence check
│   ├── minimal.obf               # hand-crafted minimal valid example for unit tests
│   └── tiny.obz                  # hand-crafted 2-board ZIP for ZIP-import tests
docs/decisions/
└── 0006-fflate-for-obz.md        # new ADR
```

## Sample boards for testing

The user's `PrAACtical Core - 36 words.obf` is a real-world test case; we **don't check it into the repo** without confirming its licence (most PrAACtical AAC sample boards are CC-licensed but we should verify the specific file). For unit tests we hand-author a `minimal.obf` and `tiny.obz` to control the test inputs and avoid a third-party licence dependency in the test fixtures.

## Risks and mitigations

| Risk | Likelihood | Mitigation |
|---|---|---|
| `.obz` imports include external image URLs that fail offline | High | Detect external URLs at import time; warn and offer to "skip these images" or "import anyway" |
| Big `.obz` exceeds IndexedDB quota | Low | Quota error handling; suggest deleting old imported boards via Settings |
| OBF version drift (the format does evolve) | Medium | Stick to OBF 0.1 spec for now; tolerate unknown fields; add tests when new versions are spec'd |
| Vocabulary uses image formats we can't render | Low | Accept SVG/PNG/JPG/WebP; fall back to emoji for anything else |
| Blob URLs leaked across imports | Medium | Track and `revokeObjectURL` when a board is deleted or replaced |

## Constitution alignment

- I (spec-driven): this plan + spec exist; tasks come next.
- II (child experience effortless): import is carer-only; child sees the resulting board, not the import flow.
- III (privacy on-device): imports never leave the device.
- IV (tests own pipeline): both importers get Vitest suites with hand-authored fixtures; the e2e test imports a real OBF.
- V (strict TS): OBF schema typed via Zod or a hand-written type guard at the import boundary; everything inside the app stays in our existing `AacConfig` shape.
- VI / VII (no flashing / offline-first): nothing in this feature affects either.

## Out of scope (deferred)

- OBF export.
- OBF audio (`sounds[]`).
- Authoring UI inside the app.
- Sharing imported boards between profiles (we have one profile in MVP).
- The blink-as-selector and discrete vote-buffer ideas from Lesson 11 — unrelated.
