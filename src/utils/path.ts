/**
 * Resolves an in-app asset path against Vite's `import.meta.env.BASE_URL`.
 *
 * NuinTalker is deployed both at root (`/`) for local dev / preview / e2e and
 * at a sub-path (`/NuinTalker/`) on GitHub Pages. Code that hardcodes
 * `/configs/...` or `/symbols/...` would break under a sub-path. Use this
 * helper for any asset URL that the app constructs at runtime.
 *
 * Idempotent: calling `asAppPath('/foo')` a second time after BASE_URL has
 * already been applied returns the same string.
 *
 * Pass-through cases (returned unchanged):
 *   - `imported://...` URLs (resolved by the imported-boards persistence layer)
 *   - Absolute http(s) URLs
 */
export function asAppPath(input: string): string {
  if (input.startsWith('imported://')) return input
  if (/^https?:\/\//i.test(input)) return input

  const base = import.meta.env.BASE_URL // always ends with '/'
  if (base === '/' || input.startsWith(base)) return input

  return base + input.replace(/^\/+/, '')
}
