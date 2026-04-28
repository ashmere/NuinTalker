export type AacItemType = 'word' | 'phrase' | 'category'

export interface AacItem {
  id: string
  text: string
  type: AacItemType
  /** Emoji fallback. Used when no `symbol`/`imageAssetId` is supplied, or as the icon for synthetic cells (Back, More page, etc). */
  icon?: string
  /** Filename of a Mulberry SVG under `public/symbols/`, e.g. `'more.svg'`. Takes precedence over `icon` when present. */
  symbol?: string
  /**
   * Identifier for an imported Blob asset, resolved at render time via the
   * imported-boards store. Set by the OBF importer for boards that ship their
   * own embedded image assets. Takes precedence over `symbol` and `icon`.
   */
  imageAssetId?: string
  /** Reference to a linked board id (set by OBF importer for `load_board`). */
  loadBoardId?: string
  children?: AacItem[]
}

export type AacLayout = 'grid'

export interface AacConfig {
  version: string
  layout: AacLayout
  columns: number
  rows?: number
  showCameraPreview?: boolean
  showGazeCursor?: boolean
  items: AacItem[]
  /** Set by the OBF importer; `imported://<boardId>` is also the URL used to load this config. */
  boardId?: string
  /** Human-readable name for imported boards (shown in Settings list). */
  name?: string
}

export const BACK_ITEM_ID = '__back__'
export const SPEAK_ALL_ITEM_ID = '__speak_all__'
export const CLEAR_ITEM_ID = '__clear__'

export function isCategory(item: AacItem): item is AacItem & { children: AacItem[] } {
  return item.type === 'category' && Array.isArray(item.children) && item.children.length > 0
}

export function isSpeakable(item: AacItem): item is AacItem & { type: 'word' | 'phrase' } {
  return item.type === 'word' || item.type === 'phrase'
}
