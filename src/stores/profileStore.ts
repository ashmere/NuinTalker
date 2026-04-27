import { create } from 'zustand'
import { getActiveProfile, setActiveProfile } from '@/services/persistence'

interface ProfileStore {
  active: string | null
  hydrated: boolean
  hydrate(): Promise<void>
  setActive(id: string | null): Promise<void>
}

export const useProfileStore = create<ProfileStore>((set) => ({
  active: null,
  hydrated: false,
  hydrate: async () => {
    const stored = await getActiveProfile()
    set({ active: stored, hydrated: true })
  },
  setActive: async (id) => {
    set({ active: id })
    await setActiveProfile(id)
  },
}))
