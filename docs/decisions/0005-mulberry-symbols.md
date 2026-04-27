# ADR 0005 — Mulberry Symbols for AAC vocabulary icons

- Status: Accepted
- Date: 2026-04-27

## Context

The MVP shipped with emoji as the visual icon for every vocabulary cell. Emoji has three problems for the target user population (children with severe communication and cognitive disabilities, functional skills below ~5 years):

1. **OS-rendering inconsistency.** `🤝` is two skin-toned hands on macOS, a yellow handshake on Windows, a different illustration on Android. A child trained to recognise the symbol on one device may not recognise it on another.
2. **Not designed for AAC.** Emoji are designed for casual messaging. AAC symbol libraries (PCS, Bliss, ARASAAC, Mulberry) are designed for communication by users who can't read — they prioritise unambiguous representation, consistent style, and appropriate complexity for the target age.
3. **Inconsistent visual style.** Mixing 30+ emoji across a vocabulary set produces a visually noisy grid. Real AAC symbol libraries are stylistically uniform.

Three open-source AAC symbol libraries were considered:

| | Mulberry | ARASAAC | Global Symbols (aggregator) |
|---|---|---|---|
| Symbols | ~3,500 SVGs | ~12,000 SVG/PNG | Aggregates Mulberry + others |
| Distribution | Single ZIP / git clone | API + manual scrape | API |
| Licence | CC BY-SA 4.0 | CC BY-NC-SA 4.0 | Varies per included set |
| Visual style | Clean, uniform, slightly clinical | Colourful, friendly, child-engaging | Mixed |
| Offline-first fit | Excellent (static asset bundle) | Awkward (API-driven) | Awkward (per-set licences and distribution differ) |

## Decision

Adopt **Mulberry Symbols** (https://github.com/Straight-Street/mulberry-symbols, master branch).

- Selected SVGs are checked into `public/symbols/` and precached by the service worker with the rest of the app shell.
- `AacItem.symbol` (optional, e.g. `'more.svg'`) is added to the vocabulary schema.
- `AacCell` renders the symbol via `<img src="/symbols/${symbol}" />` when present, falling back to the existing emoji `icon` when absent. This makes the migration incremental — vocab YAMLs can adopt symbols word-by-word.
- A `NOTICE` file in the repo root attributes Mulberry per CC BY-SA 4.0.

## Consequences

**Wins:**
- Visual consistency across devices and OSes.
- Symbols are the industry-standard PCS-style illustrations that SLPs and AAC users recognise.
- SVG scales cleanly to any cell size without pixelation.
- CC BY-SA 4.0 is compatible with our Apache-2.0 codebase as long as the symbols carry their own attribution (NOTICE file).
- Compatible with future commercial paths (clinic licensing, school deployments) — share-alike applies to the symbol files we redistribute, not to our app code.

**Losses (accepted):**
- Mulberry symbols are slightly more "clinical" / less child-engaging than ARASAAC. The trade is for legal flexibility and offline-first simplicity.
- ~50 symbols at ~5 KB each = ~250 KB added to the precache. Acceptable.
- Some words in our vocab (`stop`, `please`, `thank you`, `bye`, `scared`, `hurt`) have no direct Mulberry match — we'll fall back to emoji for those, or use an approximation (e.g. `done` → Mulberry `finish.svg`).

## Alternatives considered

### ARASAAC (rejected)

Visually warmer and more child-friendly than Mulberry. **Rejected primarily for the licence:** CC BY-**NC**-SA 4.0 is non-commercial only. NuinTalker is a personal non-commercial project today, but the NC clause forecloses any future paid path — clinic licensing, classroom deployments, parent-pay-once. Switching libraries later would mean re-creating every vocab board, re-training the children who used the previous symbols. Better to choose a permissive licence now.

Secondary reason: ARASAAC's preferred distribution is API-driven. Bundling 3,000+ SVGs offline is possible (their data is open) but messier than Mulberry's single git-cloneable repo.

### Global Symbols aggregator (rejected for now)

A useful future tool for *finding* symbols across multiple sets, but not a primary library — different sets have different licences, styles, and naming conventions, which would harm consistency. Could be useful later for sourcing missing symbols (e.g. the ones Mulberry doesn't cover).

### Stay with emoji (rejected)

The cross-OS rendering inconsistency alone disqualifies this for a target population that depends on consistent visual recognition. The other two problems (not designed for AAC; visually noisy) reinforce the case.

## How this is rolled out

1. Selected ~50 SVGs (the words used in the default vocabulary set) checked into `public/symbols/`.
2. `public/configs/toddler.yaml` updated with `symbol:` fields for entries that have a Mulberry match. Entries without a match keep their emoji `icon`.
3. NOTICE file added with Mulberry copyright and CC BY-SA 4.0 reference.
4. Future ADRs that add new vocabulary should add the corresponding Mulberry SVGs at the same time.

## Amendment 2026-04-27 — single ARASAAC symbol for "stop"

Mulberry has no "stop" symbol — the only `stop`-related file is `backstop.svg` (sport), which is not the gesture. Mat (the project lead) decided to fill this single gap with ARASAAC pictogram #18310 ("stop", by Sergio Palao, © Government of Aragon).

The ARASAAC symbol is `public/symbols/stop.png`. Attribution is in `NOTICE`. The CC BY-NC-SA 4.0 licence on this single file means **the project must remain non-commercial as long as `stop.png` is shipped**. If commercial use is later wanted, this one symbol must be replaced (e.g. with a hand-drawn red octagon, or sourced from a permissive library). The rest of the symbol set remains Mulberry CC BY-SA 4.0 and is commercial-friendly.

This narrowly-scoped ARASAAC use does not invalidate the original ADR rejection: ARASAAC remains rejected as the *primary* library for licence reasons. We use one symbol from it where Mulberry has no alternative.

## References

- Mulberry Symbols: https://mulberrysymbols.org/
- Mulberry GitHub: https://github.com/Straight-Street/mulberry-symbols
- ARASAAC: https://arasaac.org/
- Global Symbols: https://globalsymbols.com/
- CC BY-SA 4.0: https://creativecommons.org/licenses/by-sa/4.0/
