import { unzipSync, zipSync } from 'fflate'
import type { AacConfig } from '@/types/aac'
import { parseObf } from './obfImporter'

/**
 * `.obz` (Open Board ZIP) extractor.
 * Bundle structure (per https://www.openboardformat.org/):
 *   manifest.json
 *   boards/<id>.obf
 *   images/<id>.<ext>
 *
 * The `manifest.json` is canonical — it points at the root board and lists
 * the file paths for every board and image. We trust the manifest's `paths`
 * map rather than discovering files heuristically.
 */

interface ObzManifest {
  format: string
  root: string
  paths?: {
    boards?: Record<string, string>
    images?: Record<string, string>
    sounds?: Record<string, string>
  }
}

export interface ObzImportResult {
  /** The board pointed at by `manifest.root`, with `linkedBoards` populated. */
  root: AacConfig
  /** Every board in the bundle, keyed by board id. */
  allBoards: Map<string, AacConfig>
  /** Image assets, keyed by `imageAssetId` (== OBF image id, namespaced by board). */
  assets: Map<string, Blob>
}

const TEXT = new TextDecoder('utf-8')

export function parseObz(zipBytes: Uint8Array): ObzImportResult {
  const entries = unzipSync(zipBytes)
  const manifestRaw = entries['manifest.json']
  if (!manifestRaw) {
    throw new Error('OBZ: manifest.json not found in archive')
  }

  let manifest: ObzManifest
  try {
    manifest = JSON.parse(TEXT.decode(manifestRaw)) as ObzManifest
  } catch (e) {
    throw new Error(`OBZ: manifest.json is not valid JSON (${(e as Error).message})`, {
      cause: e,
    })
  }
  if (!manifest.format || !manifest.format.startsWith('open-board-')) {
    throw new Error(`OBZ: unsupported manifest format "${manifest.format}"`)
  }
  if (typeof manifest.root !== 'string' || !manifest.root) {
    throw new Error('OBZ: manifest.root must be a non-empty string')
  }

  // Pre-resolve image asset ids so the parser can wire them into items.
  const assets = new Map<string, Blob>()
  const imagePathToAssetId = new Map<string, string>()
  const imagesByOriginalId = new Map<string, string>() // OBF image id → namespaced asset id
  if (manifest.paths?.images) {
    for (const [imageId, path] of Object.entries(manifest.paths.images)) {
      const data = entries[path]
      if (!data) continue // missing image — fall back to emoji at render time
      const contentType = guessMimeFromPath(path)
      // `data.slice()` copies into a fresh Uint8Array with its own ArrayBuffer
      // (fflate's output may be views onto a shared buffer). Required for
      // strict TypeScript Blob() type-checking.
      const blob = new Blob([data.slice()], { type: contentType })
      const assetId = imageId
      assets.set(assetId, blob)
      imagesByOriginalId.set(imageId, assetId)
      imagePathToAssetId.set(path, assetId)
    }
  }

  // Parse every board; `parseObf` is invoked once per `.obf` entry.
  const allBoards = new Map<string, AacConfig>()
  if (manifest.paths?.boards) {
    for (const [boardId, path] of Object.entries(manifest.paths.boards)) {
      const data = entries[path]
      if (!data) {
        throw new Error(`OBZ: board file missing at "${path}" (id=${boardId})`)
      }
      const cfg = parseObf(TEXT.decode(data), {
        assetIdResolver: (obfId) => imagesByOriginalId.get(obfId) ?? obfId,
      })
      // Force the canonical board id from the manifest (may differ from the
      // `.obf` body's own id field — the manifest wins).
      cfg.boardId = boardId
      allBoards.set(boardId, cfg)
    }
  }

  // Resolve the root board id. `manifest.root` is a path; find the matching id.
  const rootId =
    manifest.paths?.boards &&
    Object.entries(manifest.paths.boards).find(([, p]) => p === manifest.root)?.[0]
  if (!rootId) {
    throw new Error(`OBZ: manifest.root "${manifest.root}" doesn't match any boards path entry`)
  }
  const root = allBoards.get(rootId)
  if (!root) {
    throw new Error(`OBZ: root board "${rootId}" was referenced but not parsed`)
  }

  return { root, allBoards, assets }
}

function guessMimeFromPath(path: string): string {
  const lower = path.toLowerCase()
  if (lower.endsWith('.svg')) return 'image/svg+xml'
  if (lower.endsWith('.png')) return 'image/png'
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg'
  if (lower.endsWith('.webp')) return 'image/webp'
  if (lower.endsWith('.gif')) return 'image/gif'
  return 'application/octet-stream'
}

/** Test-only helper: pack files into a `.obz`-style ZIP byte array. */
export function packObzForTest(files: Record<string, Uint8Array>): Uint8Array {
  return zipSync(files)
}

/**
 * Parses a single `.obf` JSON string and decodes any inline `data:` image URLs
 * into Blob assets — used for `.obf` imports that aren't inside a `.obz` ZIP.
 * Returns the same shape as `parseObz` so callers can treat both formats
 * uniformly.
 */
export function parseObfWithInlineAssets(jsonSource: string): ObzImportResult {
  let raw: unknown
  try {
    raw = JSON.parse(jsonSource)
  } catch (e) {
    throw new Error(`OBF: invalid JSON (${e instanceof Error ? e.message : 'parse error'})`, {
      cause: e,
    })
  }
  const obfImages =
    (raw as {
      id?: string
      images?: Array<{ id: string; data?: string; content_type?: string }>
    }) ?? {}
  const boardId = obfImages.id ?? `import-${Date.now()}`

  const assets = new Map<string, Blob>()
  for (const img of obfImages.images ?? []) {
    if (!img.data) continue
    const blob = dataUrlToBlob(img.data, img.content_type)
    if (blob) assets.set(img.id, blob)
  }

  const cfg = parseObf(jsonSource, {
    assetIdResolver: (obfId) => obfId,
  })
  // Ensure boardId is non-empty even if the OBF body lacked an `id`.
  if (!cfg.boardId) cfg.boardId = boardId

  const allBoards = new Map<string, AacConfig>()
  allBoards.set(cfg.boardId, cfg)
  return { root: cfg, allBoards, assets }
}

function dataUrlToBlob(dataUrl: string, fallbackMime?: string): Blob | null {
  // data:[<mime>][;base64],<payload>
  const match = /^data:([^;,]+)?(;base64)?,(.*)$/i.exec(dataUrl)
  if (!match) return null
  const mime = match[1] ?? fallbackMime ?? 'application/octet-stream'
  const isBase64 = match[2] === ';base64'
  const payload = match[3] ?? ''
  if (isBase64) {
    const bin = atob(payload)
    const arr = new Uint8Array(bin.length)
    for (let i = 0; i < bin.length; i += 1) arr[i] = bin.charCodeAt(i)
    return new Blob([arr], { type: mime })
  }
  return new Blob([decodeURIComponent(payload)], { type: mime })
}
