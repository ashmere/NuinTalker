import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { useProfileStore } from './profileStore'
import * as persistence from '@/services/persistence'

beforeEach(() => {
  useProfileStore.setState({ active: null, hydrated: false })
  vi.spyOn(persistence, 'getActiveProfile').mockResolvedValue('p1')
  vi.spyOn(persistence, 'setActiveProfile').mockResolvedValue(undefined)
})

afterEach(() => {
  vi.restoreAllMocks()
})

describe('profileStore', () => {
  it('hydrates from persistence', async () => {
    await useProfileStore.getState().hydrate()
    expect(useProfileStore.getState().active).toBe('p1')
    expect(useProfileStore.getState().hydrated).toBe(true)
  })

  it('setActive persists', async () => {
    await useProfileStore.getState().setActive('p2')
    expect(useProfileStore.getState().active).toBe('p2')
    expect(persistence.setActiveProfile).toHaveBeenCalledWith('p2')
  })

  it('setActive(null) persists null', async () => {
    await useProfileStore.getState().setActive(null)
    expect(useProfileStore.getState().active).toBeNull()
    expect(persistence.setActiveProfile).toHaveBeenCalledWith(null)
  })
})
