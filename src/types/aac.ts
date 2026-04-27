export type AacItemType = 'word' | 'phrase' | 'category'

export interface AacItem {
  id: string
  text: string
  type: AacItemType
  /** Emoji fallback. Used when no `symbol` is supplied, or as the icon for synthetic cells (Back, More page, etc). */
  icon?: string
  /** Filename of a Mulberry SVG under `public/symbols/`, e.g. `'more.svg'`. Takes precedence over `icon` when present. */
  symbol?: string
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
