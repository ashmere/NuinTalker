import { createStore, del, get, set } from 'idb-keyval'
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
}
