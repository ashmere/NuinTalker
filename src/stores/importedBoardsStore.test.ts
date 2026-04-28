import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { useImportedBoardsStore } from './importedBoardsStore'
import * as persistence from '@/services/persistence'
import type { AacConfig } from '@/types/aac'

const cfg: AacConfig = {
  version: '1.0',
  layout: 'grid',
  columns: 1,
  rows: 1,
  items: [],
  boardId: 'b1',
  name: 'Board',
}

beforeEach(() => {
  useImportedBoardsStore.setState({ boards: [], hydrated: false, assets: new Map() })
  vi.spyOn(persistence, 'listImportedBoards').mockResolvedValue([
    { id: 'b1', name: 'Board', createdAt: 1, assetIds: [] },
  ])
  vi.spyOn(persistence, 'saveImportedBoard').mockResolvedValue()
  vi.spyOn(persistence, 'deleteImportedBoard').mockResolvedValue()
  vi.spyOn(persistence, 'getImportedBoard').mockResolvedValue({
    config: cfg,
    assets: new Map([['img-a', new Blob(['x'])]]),
  })
  vi.stubGlobal('URL', {
    createObjectURL: vi.fn(() => 'blob:mock'),
    revokeObjectURL: vi.fn(),
  })
})

afterEach(() => {
  vi.restoreAllMocks()
  vi.unstubAllGlobals()
})

describe('importedBoardsStore', () => {
  it('hydrates from persistence', async () => {
    await useImportedBoardsStore.getState().hydrate()
    const s = useImportedBoardsStore.getState()
    expect(s.hydrated).toBe(true)
    expect(s.boards).toHaveLength(1)
  })

  it('add() persists then refreshes the list', async () => {
    await useImportedBoardsStore.getState().add('b1', cfg, new Map())
    expect(persistence.saveImportedBoard).toHaveBeenCalledWith('b1', cfg, expect.any(Map))
    expect(useImportedBoardsStore.getState().boards).toHaveLength(1)
  })

  it('remove() deletes then refreshes', async () => {
    await useImportedBoardsStore.getState().remove('b1')
    expect(persistence.deleteImportedBoard).toHaveBeenCalledWith('b1')
  })

  it('loadAssets() creates blob URLs', async () => {
    await useImportedBoardsStore.getState().loadAssets('b1')
    const assets = useImportedBoardsStore.getState().assets
    expect(assets.size).toBe(1)
    expect(assets.get('img-a')).toBe('blob:mock')
  })

  it('unloadAssets() revokes and clears', async () => {
    await useImportedBoardsStore.getState().loadAssets('b1')
    useImportedBoardsStore.getState().unloadAssets()
    expect(useImportedBoardsStore.getState().assets.size).toBe(0)
  })
})
