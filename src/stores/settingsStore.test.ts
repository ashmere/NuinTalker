import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { useSettingsStore } from './settingsStore'
import * as persistence from '@/services/persistence'

beforeEach(() => {
  useSettingsStore.setState({
    settings: { ...persistence.DEFAULT_SETTINGS },
    hydrated: false,
  })
  vi.spyOn(persistence, 'setSettings').mockResolvedValue(undefined)
  vi.spyOn(persistence, 'getSettings').mockResolvedValue({
    ...persistence.DEFAULT_SETTINGS,
    dwellMs: 1100,
  })
})

afterEach(() => {
  vi.restoreAllMocks()
})

describe('settingsStore', () => {
  it('hydrates from persistence', async () => {
    await useSettingsStore.getState().hydrate()
    expect(useSettingsStore.getState().settings.dwellMs).toBe(1100)
    expect(useSettingsStore.getState().hydrated).toBe(true)
  })

  it('persists on update', async () => {
    await useSettingsStore.getState().update({ dwellMs: 1200 })
    expect(useSettingsStore.getState().settings.dwellMs).toBe(1200)
    expect(persistence.setSettings).toHaveBeenCalled()
  })

  it('resetToDefaults restores defaults and persists', async () => {
    await useSettingsStore.getState().update({ dwellMs: 1500 })
    await useSettingsStore.getState().resetToDefaults()
    expect(useSettingsStore.getState().settings).toEqual(persistence.DEFAULT_SETTINGS)
  })
})
