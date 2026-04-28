import yaml from 'js-yaml'
import type { AacConfig, AacItem, AacItemType } from '@/types/aac'
import { getImportedBoard } from './persistence'
import { useImportedBoardsStore } from '@/stores/importedBoardsStore'

const IMPORTED_PREFIX = 'imported://'

const VALID_TYPES: ReadonlyArray<AacItemType> = ['word', 'phrase', 'category']

function asString(value: unknown, field: string): string {
  if (typeof value !== 'string' || value.length === 0) {
    throw new Error(`Field "${field}" must be a non-empty string`)
  }
  return value
}

function asPositiveInt(value: unknown, field: string): number {
  if (typeof value !== 'number' || !Number.isInteger(value) || value <= 0) {
    throw new Error(`Field "${field}" must be a positive integer`)
  }
  return value
}

function asOptionalBool(value: unknown, field: string): boolean | undefined {
  if (value === undefined || value === null) return undefined
  if (typeof value !== 'boolean') {
    throw new Error(`Field "${field}" must be a boolean`)
  }
  return value
}

function parseItem(raw: unknown, path: string): AacItem {
  if (typeof raw !== 'object' || raw === null) {
    throw new Error(`Item at ${path} must be an object`)
  }
  const obj = raw as Record<string, unknown>
  const id = asString(obj.id, `${path}.id`)
  const text = asString(obj.text, `${path}.text`)
  const typeStr = asString(obj.type, `${path}.type`)
  if (!VALID_TYPES.includes(typeStr as AacItemType)) {
    throw new Error(
      `Item at ${path} has invalid type "${typeStr}"; expected one of ${VALID_TYPES.join(', ')}`,
    )
  }
  const type = typeStr as AacItemType
  const icon = obj.icon === undefined ? undefined : asString(obj.icon, `${path}.icon`)
  const symbol = obj.symbol === undefined ? undefined : asString(obj.symbol, `${path}.symbol`)

  let children: AacItem[] | undefined
  if (type === 'category') {
    if (!Array.isArray(obj.children) || obj.children.length === 0) {
      throw new Error(`Category "${id}" at ${path} must have a non-empty "children" array`)
    }
    children = obj.children.map((child, i) => parseItem(child, `${path}.children[${i}]`))
  } else if (obj.children !== undefined) {
    throw new Error(`Item "${id}" at ${path} is not a category but has "children"`)
  }

  return { id, text, type, icon, symbol, children }
}

export function parseConfig(yamlSource: string): AacConfig {
  if (typeof yamlSource !== 'string' || yamlSource.trim().length === 0) {
    throw new Error('Config YAML is empty')
  }

  const doc = yaml.load(yamlSource)
  if (typeof doc !== 'object' || doc === null) {
    throw new Error('Config YAML must be an object at the top level')
  }
  const obj = doc as Record<string, unknown>

  const version = asString(obj.version, 'version')
  const layoutStr = asString(obj.layout, 'layout')
  if (layoutStr !== 'grid') {
    throw new Error(`Unsupported layout "${layoutStr}"; only "grid" is supported`)
  }
  const columns = asPositiveInt(obj.columns, 'columns')
  const rows = obj.rows === undefined ? undefined : asPositiveInt(obj.rows, 'rows')
  const showCameraPreview = asOptionalBool(obj.show_camera_preview, 'show_camera_preview')
  const showGazeCursor = asOptionalBool(obj.show_gaze_cursor, 'show_gaze_cursor')

  if (!Array.isArray(obj.items)) {
    throw new Error('Field "items" must be an array')
  }
  const items = obj.items.map((item, i) => parseItem(item, `items[${i}]`))

  return {
    version,
    layout: 'grid',
    columns,
    rows,
    showCameraPreview,
    showGazeCursor,
    items,
  }
}

export async function loadConfigFromUrl(url: string, signal?: AbortSignal): Promise<AacConfig> {
  if (url.startsWith(IMPORTED_PREFIX)) {
    const id = url.slice(IMPORTED_PREFIX.length)
    const record = await getImportedBoard(id)
    if (!record) {
      throw new Error(`Imported board "${id}" not found in storage`)
    }
    // Make Blob URLs available to AacCell at render time.
    await useImportedBoardsStore.getState().loadAssets(id)
    return record.config
  }
  // Built-in YAML config — release any previously-loaded imported asset URLs.
  useImportedBoardsStore.getState().unloadAssets()
  const res = await fetch(url, { signal })
  if (!res.ok) {
    throw new Error(`Failed to load config from ${url}: HTTP ${res.status}`)
  }
  const text = await res.text()
  return parseConfig(text)
}
