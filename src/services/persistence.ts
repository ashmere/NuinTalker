import { createStore, del, get, keys, set } from 'idb-keyval'
import type { AacConfig } from '@/types/aac'
import type { CalibrationData } from '@/types/calibration'
import { IDENTITY_CALIBRATION } from '@/types/calibration'

export interface SettingsState {
  dwellMs: number
  cooldownMs: number
  exitGraceMs: number
  jitterTolerancePx: number
  gridSize: '2x2' | '2x3' | '3x3' | '3x4' | 'flank-3x3'
  vocabFile: string
  voiceId: string | null
  cameraDeviceId: string | null
  showGazeCursor: boolean
}

export const DEFAULT_SETTINGS: SettingsState = {
  dwellMs: 800,
  cooldownMs: 600,
  exitGraceMs: 150,
  jitterTolerancePx: 12,
  gridSize: 'flank-3x3',
  vocabFile: '/configs/toddler.yaml',
  voiceId: null,
  cameraDeviceId: null,
  showGazeCursor: true,
}

const KEY_SETTINGS = 'nuintalker:settings'
const KEY_SENTENCE_DRAFT = 'nuintalker:sentenceDraft'
const KEY_CALIBRATION = 'nuintalker:calibration'
const KEY_ACTIVE_PROFILE = 'nuintalker:profile:active'

// Imported board prefixes — one entry per board (config + assets serialised
// together), one entry per asset blob (referenced from the config).
const PREFIX_IMPORTED_BOARD = 'nuintalker:imported:board:'
const PREFIX_IMPORTED_ASSET = 'nuintalker:imported:asset:'

const ALL_KEYS = [KEY_SETTINGS, KEY_SENTENCE_DRAFT, KEY_CALIBRATION, KEY_ACTIVE_PROFILE]

const store = createStore('nuintalker', 'kv')

export async function getSettings(): Promise<SettingsState> {
  const stored = await get<SettingsState>(KEY_SETTINGS, store)
  if (!stored) return { ...DEFAULT_SETTINGS }
  return { ...DEFAULT_SETTINGS, ...stored }
}

export async function setSettings(settings: SettingsState): Promise<void> {
  await set(KEY_SETTINGS, settings, store)
}

export async function getSentenceDraft(): Promise<string[]> {
  const stored = await get<string[]>(KEY_SENTENCE_DRAFT, store)
  return stored ?? []
}

export async function setSentenceDraft(words: string[]): Promise<void> {
  await set(KEY_SENTENCE_DRAFT, words, store)
}

export async function getCalibration(): Promise<CalibrationData> {
  const stored = await get<CalibrationData>(KEY_CALIBRATION, store)
  return stored ?? { ...IDENTITY_CALIBRATION }
}

export async function setCalibration(cal: CalibrationData): Promise<void> {
  await set(KEY_CALIBRATION, cal, store)
}

export async function getActiveProfile(): Promise<string | null> {
  const stored = await get<string>(KEY_ACTIVE_PROFILE, store)
  return stored ?? null
}

export async function setActiveProfile(id: string | null): Promise<void> {
  if (id === null) {
    await del(KEY_ACTIVE_PROFILE, store)
  } else {
    await set(KEY_ACTIVE_PROFILE, id, store)
  }
}

export async function clearAll(): Promise<void> {
  await Promise.all(ALL_KEYS.map((k) => del(k, store)))
  // Also wipe imported boards / assets.
  const allKeys = (await keys(store)) as string[]
  await Promise.all(
    allKeys
      .filter((k) => k.startsWith(PREFIX_IMPORTED_BOARD) || k.startsWith(PREFIX_IMPORTED_ASSET))
      .map((k) => del(k, store)),
  )
}

// ---- Imported boards (OBF/OBZ) -------------------------------------------------

export interface ImportedBoardSummary {
  id: string
  name: string
  createdAt: number
  /**
   * Asset ids belonging to this board. Stored alongside the summary so we can
   * delete a board's assets without scanning the whole IndexedDB.
   */
  assetIds: string[]
}

export interface ImportedBoardRecord {
  summary: ImportedBoardSummary
  config: AacConfig
}

function boardKey(id: string): string {
  return `${PREFIX_IMPORTED_BOARD}${id}`
}

function assetKey(boardId: string, assetId: string): string {
  return `${PREFIX_IMPORTED_ASSET}${boardId}:${assetId}`
}

export async function saveImportedBoard(
  id: string,
  config: AacConfig,
  assets: Map<string, Blob>,
): Promise<void> {
  const summary: ImportedBoardSummary = {
    id,
    name: config.name ?? id,
    createdAt: Date.now(),
    assetIds: Array.from(assets.keys()),
  }
  await set(boardKey(id), { summary, config } satisfies ImportedBoardRecord, store)
  await Promise.all(
    Array.from(assets.entries()).map(([assetId, blob]) => set(assetKey(id, assetId), blob, store)),
  )
}

export async function getImportedBoard(
  id: string,
): Promise<{ config: AacConfig; assets: Map<string, Blob> } | null> {
  const record = await get<ImportedBoardRecord>(boardKey(id), store)
  if (!record) return null
  const assets = new Map<string, Blob>()
  await Promise.all(
    record.summary.assetIds.map(async (aid) => {
      const blob = await get<Blob>(assetKey(id, aid), store)
      if (blob) assets.set(aid, blob)
    }),
  )
  return { config: record.config, assets }
}

export async function listImportedBoards(): Promise<ImportedBoardSummary[]> {
  const allKeys = (await keys(store)) as string[]
  const boardKeys = allKeys.filter((k) => k.startsWith(PREFIX_IMPORTED_BOARD))
  const records = await Promise.all(boardKeys.map((k) => get<ImportedBoardRecord>(k, store)))
  return records
    .filter((r): r is ImportedBoardRecord => r !== undefined)
    .map((r) => r.summary)
    .sort((a, b) => b.createdAt - a.createdAt)
}

export async function deleteImportedBoard(id: string): Promise<void> {
  const record = await get<ImportedBoardRecord>(boardKey(id), store)
  if (!record) return
  await Promise.all(record.summary.assetIds.map((aid) => del(assetKey(id, aid), store)))
  await del(boardKey(id), store)
}
