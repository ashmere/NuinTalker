import { create } from 'zustand'
import type { AacConfig } from '@/types/aac'
import {
  deleteImportedBoard,
  getImportedBoard,
  listImportedBoards,
  saveImportedBoard,
  type ImportedBoardSummary,
} from '@/services/persistence'

interface ImportedBoardsStore {
  boards: ImportedBoardSummary[]
  hydrated: boolean
  /**
   * Live cache of the currently-loaded imported board's assets, keyed by
   * imageAssetId. Populated by `loadAssets(boardId)` and consumed by
   * components rendering Blob URLs. Cleared (with revoke) on `unloadAssets`.
   */
  assets: Map<string, string>
  hydrate: () => Promise<void>
  add: (boardId: string, config: AacConfig, assets: Map<string, Blob>) => Promise<void>
  remove: (boardId: string) => Promise<void>
  loadAssets: (boardId: string) => Promise<void>
  unloadAssets: () => void
}

function revokeAll(map: Map<string, string>): void {
  for (const url of map.values()) {
    try {
      URL.revokeObjectURL(url)
    } catch {
      // ignore — Node test env may not implement revoke
    }
  }
}

export const useImportedBoardsStore = create<ImportedBoardsStore>((set, get) => ({
  boards: [],
  hydrated: false,
  assets: new Map(),
  hydrate: async () => {
    const list = await listImportedBoards()
    set({ boards: list, hydrated: true })
  },
  add: async (boardId, config, assetBlobs) => {
    await saveImportedBoard(boardId, config, assetBlobs)
    const list = await listImportedBoards()
    set({ boards: list })
  },
  remove: async (boardId) => {
    await deleteImportedBoard(boardId)
    const list = await listImportedBoards()
    set({ boards: list })
  },
  loadAssets: async (boardId) => {
    revokeAll(get().assets)
    const fetched = await getImportedBoard(boardId)
    if (!fetched) {
      set({ assets: new Map() })
      return
    }
    const next = new Map<string, string>()
    fetched.assets.forEach((blob, id) => {
      next.set(id, URL.createObjectURL(blob))
    })
    set({ assets: next })
  },
  unloadAssets: () => {
    revokeAll(get().assets)
    set({ assets: new Map() })
  },
}))
