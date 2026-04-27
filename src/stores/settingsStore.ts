import { create } from 'zustand'
import { DEFAULT_SETTINGS, getSettings, setSettings } from '@/services/persistence'
import type { SettingsState } from '@/services/persistence'

interface SettingsStore {
  settings: SettingsState
  hydrated: boolean
  hydrate(): Promise<void>
  update(patch: Partial<SettingsState>): Promise<void>
  resetToDefaults(): Promise<void>
}

export const useSettingsStore = create<SettingsStore>((set, get) => ({
  settings: { ...DEFAULT_SETTINGS },
  hydrated: false,
  hydrate: async () => {
    const stored = await getSettings()
    set({ settings: stored, hydrated: true })
  },
  update: async (patch) => {
    const next = { ...get().settings, ...patch }
    set({ settings: next })
    await setSettings(next)
  },
  resetToDefaults: async () => {
    set({ settings: { ...DEFAULT_SETTINGS } })
    await setSettings({ ...DEFAULT_SETTINGS })
  },
}))
