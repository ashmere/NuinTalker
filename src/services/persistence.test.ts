import { afterEach, describe, expect, it } from 'vitest'
import {
  DEFAULT_SETTINGS,
  clearAll,
  getActiveProfile,
  getCalibration,
  getSentenceDraft,
  getSettings,
  setActiveProfile,
  setCalibration,
  setSentenceDraft,
  setSettings,
} from './persistence'
import { IDENTITY_CALIBRATION } from '@/types/calibration'

afterEach(async () => {
  await clearAll()
})

describe('persistence.settings', () => {
  it('returns defaults when nothing is stored', async () => {
    const settings = await getSettings()
    expect(settings).toEqual(DEFAULT_SETTINGS)
  })

  it('round-trips a partial update', async () => {
    await setSettings({ ...DEFAULT_SETTINGS, dwellMs: 1200 })
    const back = await getSettings()
    expect(back.dwellMs).toBe(1200)
    expect(back.cooldownMs).toBe(DEFAULT_SETTINGS.cooldownMs)
  })
})

describe('persistence.sentenceDraft', () => {
  it('defaults to an empty array', async () => {
    expect(await getSentenceDraft()).toEqual([])
  })

  it('round-trips an array of words', async () => {
    await setSentenceDraft(['I', 'want', 'More'])
    expect(await getSentenceDraft()).toEqual(['I', 'want', 'More'])
  })
})

describe('persistence.calibration', () => {
  it('defaults to identity', async () => {
    expect(await getCalibration()).toEqual(IDENTITY_CALIBRATION)
  })

  it('round-trips a fitted transform', async () => {
    const cal = { a: 1.1, b: 0.01, c: -0.02, d: 0.03, e: 0.95, f: 0.04 }
    await setCalibration(cal)
    expect(await getCalibration()).toEqual(cal)
  })
})

describe('persistence.activeProfile', () => {
  it('defaults to null', async () => {
    expect(await getActiveProfile()).toBeNull()
  })

  it('round-trips a profile id', async () => {
    await setActiveProfile('p1')
    expect(await getActiveProfile()).toBe('p1')
  })
})

describe('persistence.clearAll', () => {
  it('empties all stored values', async () => {
    await setSettings({ ...DEFAULT_SETTINGS, dwellMs: 1100 })
    await setSentenceDraft(['Hi'])
    await setCalibration({ a: 2, b: 0, c: 0, d: 0, e: 2, f: 0 })
    await setActiveProfile('p1')
    await clearAll()
    expect(await getSettings()).toEqual(DEFAULT_SETTINGS)
    expect(await getSentenceDraft()).toEqual([])
    expect(await getCalibration()).toEqual(IDENTITY_CALIBRATION)
    expect(await getActiveProfile()).toBeNull()
  })
})
