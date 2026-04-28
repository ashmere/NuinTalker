import { afterEach, describe, expect, it } from 'vitest'
import {
  clearAll,
  deleteImportedBoard,
  getImportedBoard,
  listImportedBoards,
  saveImportedBoard,
} from './persistence'
import type { AacConfig } from '@/types/aac'

afterEach(async () => {
  await clearAll()
})

function makeConfig(boardId: string, name: string): AacConfig {
  return {
    version: '1.0',
    layout: 'grid',
    columns: 2,
    rows: 1,
    items: [{ id: 'a', text: 'A', type: 'word' }],
    boardId,
    name,
  }
}

function makeBlob(text: string): Blob {
  return new Blob([new TextEncoder().encode(text)], { type: 'image/png' })
}

describe('persistence.importedBoards', () => {
  it('round-trips a board and its assets', async () => {
    const cfg = makeConfig('b1', 'Board One')
    const assets = new Map<string, Blob>([
      ['img-a', makeBlob('alpha')],
      ['img-b', makeBlob('beta')],
    ])
    await saveImportedBoard('b1', cfg, assets)

    const fetched = await getImportedBoard('b1')
    expect(fetched).not.toBeNull()
    expect(fetched!.config.name).toBe('Board One')
    expect(fetched!.assets.size).toBe(2)
    expect(fetched!.assets.has('img-a')).toBe(true)
    expect(fetched!.assets.has('img-b')).toBe(true)
  })

  it('lists imported boards newest-first', async () => {
    await saveImportedBoard('first', makeConfig('first', 'First'), new Map())
    await new Promise((r) => setTimeout(r, 5))
    await saveImportedBoard('second', makeConfig('second', 'Second'), new Map())
    const list = await listImportedBoards()
    expect(list.map((s) => s.id)).toEqual(['second', 'first'])
  })

  it('returns null for unknown ids', async () => {
    expect(await getImportedBoard('nope')).toBeNull()
  })

  it('deletes a board and all its assets', async () => {
    const assets = new Map([['img-a', makeBlob('alpha')]])
    await saveImportedBoard('b1', makeConfig('b1', 'X'), assets)
    expect(await getImportedBoard('b1')).not.toBeNull()
    await deleteImportedBoard('b1')
    expect(await getImportedBoard('b1')).toBeNull()
    const list = await listImportedBoards()
    expect(list).toHaveLength(0)
  })

  it('clearAll removes imported boards too', async () => {
    await saveImportedBoard('b1', makeConfig('b1', 'X'), new Map())
    await clearAll()
    expect(await listImportedBoards()).toHaveLength(0)
  })
})
