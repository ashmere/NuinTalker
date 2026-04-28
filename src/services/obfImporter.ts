import type { AacConfig, AacItem, AacItemType } from '@/types/aac'

/**
 * Open Board Format 0.1 ingest.
 * Spec: https://www.openboardformat.org/
 *
 * The parser is **pure**: takes the raw JSON string, returns a typed `AacConfig`.
 * Image binary data is NOT decoded here — the importer downstream resolves
 * `image_id` references against the bundle's `images[]` and stores Blobs
 * separately. This keeps the parser deterministic and side-effect-free.
 */

interface ObfButton {
  /** OBF allows numeric ids (CoughDrop exports use them); we normalise to string. */
  id: string | number
  label: string
  vocalization?: string
  image_id?: string | number
  load_board?: { id?: string | number; name?: string; path?: string }
  hidden?: boolean
}

/** Normalise an OBF id (string or number) to a string. */
function idStr(id: unknown): string {
  if (typeof id === 'string') return id
  if (typeof id === 'number' && Number.isFinite(id)) return String(id)
  throw new Error(`OBF: id must be a string or number, got ${typeof id}`)
}

interface ObfImage {
  id: string
  url?: string
  data?: string // base64 data URL
  path?: string // file path inside an .obz
  content_type?: string
  width?: number
  height?: number
}

interface ObfBoard {
  format?: string
  id: string
  name?: string
  description_html?: string
  buttons?: ObfButton[]
  grid?: { rows: number; columns: number; order: Array<Array<string | null>> }
  images?: ObfImage[]
}

const SUPPORTED_FORMAT_PREFIX = 'open-board-'

function asString(v: unknown, field: string): string {
  if (typeof v !== 'string' || v.length === 0) {
    throw new Error(`OBF: field "${field}" must be a non-empty string`)
  }
  return v
}

function asPositiveInt(v: unknown, field: string): number {
  if (typeof v !== 'number' || !Number.isInteger(v) || v <= 0) {
    throw new Error(`OBF: field "${field}" must be a positive integer`)
  }
  return v
}

/**
 * Parses the OBF JSON. The optional `assetIdResolver` lets the caller decide
 * how to map an OBF `image_id` to an internal `imageAssetId`. By default we
 * use the OBF id as-is (suitable for single-board imports where the importer
 * stores the asset under the same id).
 */
export function parseObf(
  jsonSource: string,
  options: { assetIdResolver?: (obfImageId: string) => string } = {},
): AacConfig {
  if (typeof jsonSource !== 'string' || jsonSource.trim().length === 0) {
    throw new Error('OBF: input is empty')
  }
  let raw: unknown
  try {
    raw = JSON.parse(jsonSource)
  } catch (e) {
    throw new Error(`OBF: invalid JSON (${e instanceof Error ? e.message : 'parse error'})`, {
      cause: e,
    })
  }
  if (typeof raw !== 'object' || raw === null) {
    throw new Error('OBF: top-level must be an object')
  }
  const board = raw as ObfBoard

  const format = asString(board.format, 'format')
  if (!format.startsWith(SUPPORTED_FORMAT_PREFIX)) {
    throw new Error(`OBF: unsupported format "${format}" (expected ${SUPPORTED_FORMAT_PREFIX}…)`)
  }

  const id = asString(board.id, 'id')
  const name = typeof board.name === 'string' ? board.name : undefined

  if (!Array.isArray(board.buttons)) {
    throw new Error('OBF: `buttons` must be an array')
  }
  if (!board.grid || typeof board.grid !== 'object') {
    throw new Error('OBF: `grid` is required')
  }
  const rows = asPositiveInt(board.grid.rows, 'grid.rows')
  const columns = asPositiveInt(board.grid.columns, 'grid.columns')
  const order = board.grid.order
  if (!Array.isArray(order)) {
    throw new Error('OBF: `grid.order` must be a 2D array')
  }

  const buttonsById = new Map<string, ObfButton>()
  for (const b of board.buttons) {
    if (!b) continue
    let bid: string
    try {
      bid = idStr(b.id)
    } catch {
      throw new Error('OBF: every button needs an `id` (string or number)')
    }
    if (typeof b.label !== 'string') {
      throw new Error(`OBF: button "${bid}" needs a string label`)
    }
    buttonsById.set(bid, b)
  }

  const resolveAsset = options.assetIdResolver ?? ((s) => s)

  // Walk the grid in row-major order — preserves the carer's intended layout
  // when the order array isn't a perfectly rectangular fill.
  const items: AacItem[] = []
  for (let r = 0; r < order.length; r += 1) {
    const rowArr = order[r]
    if (!Array.isArray(rowArr)) continue
    for (let c = 0; c < rowArr.length; c += 1) {
      const cellId = rowArr[c]
      // null entries are valid OBF ("empty" cell); skip silently.
      if (cellId === null || cellId === undefined) continue
      const buttonId = idStr(cellId)
      const btn = buttonsById.get(buttonId)
      if (!btn) {
        throw new Error(`OBF: grid references unknown button id "${buttonId}" at row ${r} col ${c}`)
      }
      if (btn.hidden) continue
      items.push(buttonToAacItem(btn, resolveAsset))
    }
  }

  return {
    version: '1.0',
    layout: 'grid',
    columns,
    rows,
    items,
    boardId: id,
    name,
  }
}

function buttonToAacItem(btn: ObfButton, resolveAsset: (id: string) => string): AacItem {
  const text = btn.vocalization && btn.vocalization.length > 0 ? btn.vocalization : btn.label
  const type: AacItemType = btn.load_board ? 'category' : inferType(text)
  const bid = idStr(btn.id)
  const item: AacItem = {
    id: bid,
    text,
    type,
  }
  if (btn.image_id !== undefined && btn.image_id !== null) {
    item.imageAssetId = resolveAsset(idStr(btn.image_id))
  }
  if (btn.load_board) {
    const loadBoardRawId = btn.load_board.id ?? btn.load_board.path ?? `${bid}-loaded`
    item.loadBoardId = idStr(loadBoardRawId)
    // Provide a stub child so the AacGrid considers this a renderable category
    // even before the linked board is resolved. The Home screen will replace
    // this on navigate by loading the linked board's items.
    item.children = []
  }
  return item
}

/** Treat anything containing whitespace as a phrase, single-token strings as words. */
function inferType(text: string): AacItemType {
  return /\s/.test(text.trim()) ? 'phrase' : 'word'
}
