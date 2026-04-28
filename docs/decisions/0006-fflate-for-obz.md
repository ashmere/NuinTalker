# ADR 0006 — fflate for in-browser ZIP extraction

- Status: Accepted
- Date: 2026-04-27

## Context

Spec [`002-obf-import`](../../specs/002-obf-import/spec.md) requires importing `.obz` files (Open Board Format bundles), which are ZIP archives containing a `manifest.json`, multiple `.obf` board JSON files, and image assets. We need to extract these in the browser, fully on-device (no upload to a server) and offline-capable.

Per the constitution, new core dependencies require an ADR.

## Options considered

| Library | Bundle size (gzipped) | API style | Notes |
|---|---|---|---|
| **`fflate`** | ~12 KB | Function-based, async + sync | Smallest mature browser ZIP reader. Used by Vite and many other tools. Supports streaming. |
| `jszip` | ~30 KB | Class-based | Most popular, has features we don't need (write, password, large-file streaming with chunks). |
| Manual decode (DEFLATE in user code) | ~3 KB but ~300 LOC | n/a | Too much code to maintain for a ZIP-format edge case (multi-byte file names, file headers, central directory). |
| Skip ZIP support; require `.obf` only | 0 KB | n/a | Removes a primary OBF use case — `.obz` is the only realistic format for multi-board vocabularies. |

## Decision

Adopt **`fflate`** (https://github.com/101arrowz/fflate, MIT licence).

- Imported via `import { unzipSync } from 'fflate'` in `src/services/obzImporter.ts`.
- We use `unzipSync` (not the async streaming variant) because `.obz` files are small enough (typically < 5 MB; CoughDrop public sets are < 10 MB) that synchronous decode in a `requestIdleCallback` slot is acceptable, and the API is simpler.
- No new build-time dep; `fflate` is a runtime dep imported by user code.

## Consequences

**Wins:**
- ~12 KB added to the bundle. App shell stays well under the 250 KB budget.
- MIT licence, compatible with our Apache-2.0 codebase.
- Battle-tested (Vite uses it; ~100k weekly downloads).
- Synchronous API matches the simplicity of our existing parsers.

**Losses (accepted):**
- One more runtime dep to track.
- `unzipSync` blocks the main thread for the duration of the unzip — for very large `.obz` files this could feel laggy. Mitigation: if a real-world `.obz` exceeds ~10 MB, switch to the async streaming variant (`unzip` callback-style) without changing the import surface.

## Alternatives considered (in detail)

### `jszip` (rejected)

The most popular library, but ~3× the bundle size. Its main advantage — write support — we don't need (no export-to-OBZ in MVP).

### Manual decode (rejected)

DEFLATE itself is well-documented (RFC 1951) and compact, but we'd also need a ZIP central-directory parser, EOCD handling, multi-byte filename handling, and edge cases for empty entries. ~300 LOC of code we'd own forever, for a problem already solved by a 12 KB library.

### Skip ZIP support (rejected)

Without `.obz` we'd be limited to single-board imports. The user's example file (`PrAACtical Core - 36 words.obf`) is a single `.obf` — but most published AAC sets (CoughDrop public boards, OpenAAC) are `.obz`. Long-term support for `.obz` is part of the value proposition.

## References

- fflate: https://github.com/101arrowz/fflate
- Open Board Format spec: https://www.openboardformat.org/
- OBF import spec: [`specs/002-obf-import/spec.md`](../../specs/002-obf-import/spec.md)
