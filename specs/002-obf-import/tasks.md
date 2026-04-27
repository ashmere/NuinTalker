# Tasks: OBF / OBZ Vocabulary Import

**Spec**: [spec.md](spec.md)
**Plan**: [plan.md](plan.md)
**Created**: 2026-04-27

Bottom-up TDD. Each task lists the files it touches and how to verify before moving on. Don't start a task until the previous task's verification passes.

## OBF1 — ADR for `fflate`

- **Files**: `docs/decisions/0006-fflate-for-obz.md`
- **Rationale**: Per the constitution, new core dependencies require an ADR. `fflate` is ~12 kB gzipped, async, and the smallest mature browser ZIP reader. Alternatives considered: `jszip` (3× larger, has features we don't need), inline-decode (too much code to maintain).
- **Verify**: ADR file exists and links to the OBF import spec.

## OBF2 — Type extensions

- **Files**: `src/types/aac.ts`
- **Adds**: optional `imageAssetId?: string` on `AacItem` (resolves to a Blob URL at render time); optional `boardId?: string` on `AacConfig` (round-trips with persistence).
- **Verify**: `npm run typecheck` clean. No existing tests change behaviour.

## OBF3 — `.obf` parser (pure)

- **Files**: `src/services/obfImporter.ts` + `.test.ts`, `specs/002-obf-import/fixtures/minimal.obf`
- **Exports**: `parseObf(json: string): AacConfig`. Pure: takes the raw JSON string, returns the typed config. Throws on schema violations.
- **Tests**:
  - Round-trips the hand-authored `minimal.obf` (3 buttons, 2×2 grid, 1 inline image) into a valid `AacConfig`.
  - Maps OBF `vocalization` → `AacItem.text` when present; falls back to `label`.
  - Maps OBF grid `(rows, columns)` to the closest supported `gridSize`.
  - Maps OBF `image_id` → `imageAssetId`; the asset itself is resolved later in OBF4.
  - Throws on missing `format` field, unknown OBF version, malformed grid, etc.
- **Verify**: tests green.

## OBF4 — `.obz` extractor (uses `fflate`)

- **Files**: `src/services/obzImporter.ts` + `.test.ts`, `specs/002-obf-import/fixtures/tiny.obz`
- **Depends on**: OBF1 (fflate dep), OBF3 (single-board parser).
- **Exports**: `parseObz(arrayBuffer: ArrayBuffer): Promise<{ root: AacConfig; allBoards: Map<string, AacConfig>; assets: Map<string, Blob> }>`
- **Behaviour**: unzips entries, reads `manifest.json`, parses every `.obf` referenced from `paths.boards`, decodes images from `paths.images` (data URLs vs file paths). External URLs (http(s)://) are *not* fetched at import time — they're recorded in `assets` as a sentinel that the cell renderer will treat as fallback.
- **Tests**: hand-authored `tiny.obz` with 2 linked boards + one inline PNG. Assert root board and linked board both parse, image is in the assets Map.
- **Verify**: tests green.

## OBF5 — Persistence wiring

- **Files**: `src/services/persistence.ts` + `.test.ts`
- **Adds**:
  - `saveImportedBoard(id: string, board: AacConfig, assets: Map<string, Blob>): Promise<void>`
  - `getImportedBoard(id: string): Promise<{ board: AacConfig; assets: Map<string, Blob> } | null>`
  - `listImportedBoards(): Promise<Array<{ id: string; name: string; createdAt: number }>>`
  - `deleteImportedBoard(id: string): Promise<void>`
- **Tests** (with `fake-indexeddb`): round-trip a board, list it, delete it, verify clean removal of both the board entry and its asset entries.
- **Verify**: tests green.

## OBF6 — Imported-boards Zustand store

- **Files**: `src/stores/importedBoardsStore.ts` + `.test.ts`
- **State**: `{ boards: Array<{id, name, createdAt}>, hydrated: boolean, hydrate(), add(board, assets), remove(id) }`
- **Tests**: state transitions; add/remove triggers persistence.
- **Verify**: tests green.

## OBF7 — Settings: "Import board…" + imported-board picker

- **Files**: `src/screens/Settings.tsx`
- **UI**:
  - A new section "Imported boards" between Vocabulary and Voice.
  - Inside: an `<input type="file" accept=".obf,.obz">` and an Import button. On import, show a progress state, then success/failure.
  - The list of imported boards from `importedBoardsStore`, each with a Delete button.
  - The Vocabulary `<select>` is extended to include `imported://<id>` entries alongside `/configs/*.yaml`.
- **Verify**: manual — import the user's `PrAACtical Core - 36 words.obf`, confirm it appears in the list and is selectable in the Vocabulary picker.

## OBF8 — Config loader handles `imported://` URLs

- **Files**: `src/services/configLoader.ts` + `.test.ts`
- **Behaviour**: when `loadConfigFromUrl` receives a URL starting with `imported://`, it pulls from IndexedDB instead of `fetch`. Also resolves the asset Map and attaches it to the result.
- **Tests**: stub IndexedDB with a saved board, verify `loadConfigFromUrl('imported://abc')` returns the same `AacConfig`.
- **Verify**: tests green.

## OBF9 — `AacCell` renders Blob URLs from imported assets

- **Files**: `src/components/AacCell.tsx` + `.test.tsx`
- **Behaviour**: when `item.imageAssetId` is present, look up the asset Blob (via a context or store), `URL.createObjectURL()` it, render `<img src=blobUrl>`. `revokeObjectURL` on unmount.
- **Tests**: render a cell with an imageAssetId; mock the asset; assert an `<img>` is rendered with a blob URL.
- **Verify**: tests green.

## OBF10 — E2E: import a fixture `.obf` and select a cell

- **Files**: `tests/e2e/import-obf.spec.ts`
- **Test**: load the app with a stubbed profile, navigate to Settings, upload a tiny test `.obf` (Playwright supports `setInputFiles`), confirm the new board appears in the picker, switch to it, return to Home, push gaze over a known cell, assert TTS spoke the imported word.
- **Verify**: `npm run test:e2e` green headless.

## OBF11 — Manual validation with `PrAACtical Core - 36 words.obf`

- **Steps**:
  1. From Settings, click Import board…, choose the `.obf` file from `~/Downloads`.
  2. Confirm the board appears in the imported list and the Vocabulary picker.
  3. Switch the Vocabulary to it; return to Home.
  4. Confirm the grid renders the 36 words (paginated as needed) with their PrAACtical images on white card backgrounds.
  5. Dwell-select a word; confirm TTS speaks it and the sentence bar updates.
- **Verify**: all five boxes green.

## OBF12 — Documentation

- **Files**: `docs/VOCABULARY_GUIDE.md`, `README.md`
- **Adds**: section explaining how to import OBF/OBZ, where to find sample boards (PrAACtical AAC, OpenAAC, CoughDrop public sets), the offline-first caveat (external image URLs won't work).
- **Verify**: documents render and link correctly.
