import { describe, expect, it } from 'vitest'
import minimal from '../../specs/002-obf-import/fixtures/minimal.obf?raw'
import projectCore from '../../specs/002-obf-import/fixtures/project-core.obf?raw'
import { parseObf } from './obfImporter'

describe('obfImporter.parseObf', () => {
  it('parses the minimal fixture into an AacConfig', () => {
    const cfg = parseObf(minimal)
    expect(cfg.boardId).toBe('minimal')
    expect(cfg.name).toBe('Minimal Test Board')
    expect(cfg.layout).toBe('grid')
    expect(cfg.rows).toBe(2)
    expect(cfg.columns).toBe(2)
    expect(cfg.items).toHaveLength(4)
  })

  it('preserves the grid order row-by-row', () => {
    const cfg = parseObf(minimal)
    expect(cfg.items.map((i) => i.id)).toEqual(['btn-more', 'btn-help', 'btn-stop', 'btn-food'])
  })

  it('uses vocalization as text when present, falling back to label otherwise', () => {
    const cfg = parseObf(minimal)
    const more = cfg.items.find((i) => i.id === 'btn-more')!
    expect(more.text).toBe('More please') // vocalization wins
    const help = cfg.items.find((i) => i.id === 'btn-help')!
    expect(help.text).toBe('Help') // falls back to label
  })

  it('marks load_board buttons as categories', () => {
    const cfg = parseObf(minimal)
    const food = cfg.items.find((i) => i.id === 'btn-food')!
    expect(food.type).toBe('category')
    expect(food.loadBoardId).toBe('food')
    expect(food.children).toEqual([])
  })

  it('infers phrase vs word from whitespace', () => {
    const cfg = parseObf(minimal)
    const more = cfg.items.find((i) => i.id === 'btn-more')!
    expect(more.type).toBe('phrase') // "More please" has whitespace
    const help = cfg.items.find((i) => i.id === 'btn-help')!
    expect(help.type).toBe('word')
  })

  it('routes image_id through the optional asset resolver', () => {
    const cfg = parseObf(minimal, {
      assetIdResolver: (id) => `asset:${id}`,
    })
    const more = cfg.items.find((i) => i.id === 'btn-more')!
    expect(more.imageAssetId).toBe('asset:img-more')
  })

  it('throws on unsupported format', () => {
    const bad = JSON.stringify({ format: 'closed-board-7.0', id: 'x', buttons: [], grid: {} })
    expect(() => parseObf(bad)).toThrow(/format/i)
  })

  it('throws on missing grid', () => {
    const bad = JSON.stringify({ format: 'open-board-0.1', id: 'x', buttons: [] })
    expect(() => parseObf(bad)).toThrow(/grid/i)
  })

  it('throws on grid referencing unknown button id', () => {
    const bad = JSON.stringify({
      format: 'open-board-0.1',
      id: 'x',
      buttons: [{ id: 'a', label: 'A' }],
      grid: { rows: 1, columns: 1, order: [['ghost']] },
    })
    expect(() => parseObf(bad)).toThrow(/ghost/)
  })

  it('throws on empty input', () => {
    expect(() => parseObf('')).toThrow()
  })

  it('throws on invalid JSON', () => {
    expect(() => parseObf('{not json')).toThrow(/JSON/i)
  })

  it('skips hidden buttons', () => {
    const json = JSON.stringify({
      format: 'open-board-0.1',
      id: 'x',
      buttons: [
        { id: 'a', label: 'A' },
        { id: 'b', label: 'B', hidden: true },
      ],
      grid: { rows: 1, columns: 2, order: [['a', 'b']] },
    })
    const cfg = parseObf(json)
    expect(cfg.items.map((i) => i.id)).toEqual(['a'])
  })

  it('coerces numeric button ids to strings', () => {
    const json = JSON.stringify({
      format: 'open-board-0.1',
      id: 'numeric',
      buttons: [
        { id: 1, label: 'one' },
        { id: 2, label: 'two' },
      ],
      grid: { rows: 1, columns: 2, order: [[1, 2]] },
    })
    const cfg = parseObf(json)
    expect(cfg.items.map((i) => i.id)).toEqual(['1', '2'])
  })

  it('treats null cells in grid.order as empty (no error)', () => {
    const json = JSON.stringify({
      format: 'open-board-0.1',
      id: 'with-null',
      buttons: [{ id: 'a', label: 'A' }],
      grid: { rows: 1, columns: 3, order: [['a', null, null]] },
    })
    const cfg = parseObf(json)
    expect(cfg.items.map((i) => i.id)).toEqual(['a'])
  })
})

describe('obfImporter.parseObf — Project Core (real-world fixture)', () => {
  it('parses the 36-button Project Core board from openboardformat.org', () => {
    const cfg = parseObf(projectCore)
    expect(cfg.boardId).toBe('1_66080')
    expect(cfg.rows).toBe(6)
    expect(cfg.columns).toBe(6)
    expect(cfg.items).toHaveLength(36)
  })

  it('every Project Core button has a string id and an imageAssetId', () => {
    const cfg = parseObf(projectCore)
    for (const item of cfg.items) {
      expect(typeof item.id).toBe('string')
      expect(item.imageAssetId).toBeDefined()
      expect(typeof item.imageAssetId).toBe('string')
    }
  })

  it('preserves the button labels (first row: like / want / get / make / good / more)', () => {
    const cfg = parseObf(projectCore)
    expect(cfg.items.slice(0, 6).map((i) => i.text.toLowerCase())).toEqual([
      'like',
      'want',
      'get',
      'make',
      'good',
      'more',
    ])
  })
})
