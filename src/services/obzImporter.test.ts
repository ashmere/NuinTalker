/**
 * @vitest-environment node
 *
 * fflate's `unzipSync` mis-keys entries under jsdom (the default environment
 * for this project) — every entry comes back with a numeric path suffix,
 * making `entries['manifest.json']` undefined. The actual browser runtime
 * works correctly. Run these tests in node so the parser logic is tested
 * against the real fflate output shape.
 */
import { describe, expect, it } from 'vitest'
import { packObzForTest, parseObz } from './obzImporter'

const ENC = new TextEncoder()

function rootBoard(): string {
  return JSON.stringify({
    format: 'open-board-0.1',
    id: 'root',
    name: 'Root',
    buttons: [
      { id: 'a', label: 'Apple', image_id: 'img-apple' },
      {
        id: 'food',
        label: 'Food',
        load_board: { id: 'food', name: 'Food', path: 'boards/food.obf' },
      },
    ],
    grid: { rows: 1, columns: 2, order: [['a', 'food']] },
  })
}

function foodBoard(): string {
  return JSON.stringify({
    format: 'open-board-0.1',
    id: 'food',
    name: 'Food',
    buttons: [{ id: 'water', label: 'Water' }],
    grid: { rows: 1, columns: 1, order: [['water']] },
  })
}

function manifest(): string {
  return JSON.stringify({
    format: 'open-board-0.1',
    root: 'boards/root.obf',
    paths: {
      boards: { root: 'boards/root.obf', food: 'boards/food.obf' },
      images: { 'img-apple': 'images/apple.png' },
    },
  })
}

const PNG_PIXEL = new Uint8Array([
  0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00,
])

function buildTinyObz(): Uint8Array {
  return packObzForTest({
    'manifest.json': ENC.encode(manifest()),
    'boards/root.obf': ENC.encode(rootBoard()),
    'boards/food.obf': ENC.encode(foodBoard()),
    'images/apple.png': PNG_PIXEL,
  })
}

describe('obzImporter.parseObz', () => {
  it('parses the root and all linked boards from a minimal .obz', () => {
    const result = parseObz(buildTinyObz())
    expect(result.root.boardId).toBe('root')
    expect(result.allBoards.size).toBe(2)
    expect(result.allBoards.has('food')).toBe(true)
  })

  it('extracts image assets keyed by their OBF image id', () => {
    const result = parseObz(buildTinyObz())
    expect(result.assets.size).toBe(1)
    const blob = result.assets.get('img-apple')!
    expect(blob).toBeInstanceOf(Blob)
    expect(blob.type).toBe('image/png')
  })

  it('wires image_id on a button to imageAssetId on the AacItem', () => {
    const result = parseObz(buildTinyObz())
    const appleItem = result.root.items.find((i) => i.id === 'a')!
    expect(appleItem.imageAssetId).toBe('img-apple')
  })

  it('marks load_board buttons as categories with a loadBoardId', () => {
    const result = parseObz(buildTinyObz())
    const foodItem = result.root.items.find((i) => i.id === 'food')!
    expect(foodItem.type).toBe('category')
    expect(foodItem.loadBoardId).toBe('food')
  })

  it('throws when manifest.json is missing', () => {
    const bytes = packObzForTest({ 'boards/root.obf': ENC.encode(rootBoard()) })
    expect(() => parseObz(bytes)).toThrow(/manifest/i)
  })

  it('throws when manifest.format is unsupported', () => {
    const bytes = packObzForTest({
      'manifest.json': ENC.encode(JSON.stringify({ format: 'closed-7', root: '' })),
    })
    expect(() => parseObz(bytes)).toThrow(/format/i)
  })

  it('throws when manifest.root path doesn’t match any boards entry', () => {
    const bytes = packObzForTest({
      'manifest.json': ENC.encode(
        JSON.stringify({
          format: 'open-board-0.1',
          root: 'boards/missing.obf',
          paths: { boards: { x: 'boards/x.obf' } },
        }),
      ),
      'boards/x.obf': ENC.encode(rootBoard().replace('"id": "root"', '"id": "x"')),
    })
    expect(() => parseObz(bytes)).toThrow(/root/i)
  })
})
