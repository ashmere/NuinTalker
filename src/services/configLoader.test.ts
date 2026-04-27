import { describe, expect, it } from 'vitest'
import { parseConfig } from './configLoader'

const TODDLER_YAML = `
version: "1.0"
layout: "grid"
columns: 2
show_camera_preview: false
show_gaze_cursor: false
items:
  - id: "more"
    text: "More"
    type: "word"
    icon: "➕"
  - id: "food_category"
    text: "Food"
    type: "category"
    icon: "🍎"
    children:
      - id: "water"
        text: "Water"
        type: "word"
        icon: "💧"
`.trim()

describe('configLoader.parseConfig', () => {
  it('parses a valid grid config with mixed items and categories', () => {
    const cfg = parseConfig(TODDLER_YAML)

    expect(cfg.version).toBe('1.0')
    expect(cfg.layout).toBe('grid')
    expect(cfg.columns).toBe(2)
    expect(cfg.showCameraPreview).toBe(false)
    expect(cfg.showGazeCursor).toBe(false)
    expect(cfg.items).toHaveLength(2)

    const more = cfg.items[0]!
    expect(more.id).toBe('more')
    expect(more.text).toBe('More')
    expect(more.type).toBe('word')
    expect(more.icon).toBe('➕')

    const food = cfg.items[1]!
    expect(food.type).toBe('category')
    expect(food.children).toBeDefined()
    expect(food.children).toHaveLength(1)
    expect(food.children?.[0]?.text).toBe('Water')
  })

  it('preserves emoji icons exactly', () => {
    const cfg = parseConfig(TODDLER_YAML)
    expect(cfg.items[0]?.icon).toBe('➕')
    expect(cfg.items[1]?.icon).toBe('🍎')
    expect(cfg.items[1]?.children?.[0]?.icon).toBe('💧')
  })

  it('throws when version is missing', () => {
    expect(() =>
      parseConfig(`
layout: "grid"
columns: 2
items: []
`),
    ).toThrow(/version/i)
  })

  it('throws when items is not an array', () => {
    expect(() =>
      parseConfig(`
version: "1.0"
layout: "grid"
columns: 2
items: "nope"
`),
    ).toThrow(/items/i)
  })

  it('throws when an item has an invalid type', () => {
    expect(() =>
      parseConfig(`
version: "1.0"
layout: "grid"
columns: 2
items:
  - id: "x"
    text: "X"
    type: "bogus"
`),
    ).toThrow(/type/i)
  })

  it('throws when a category has no children', () => {
    expect(() =>
      parseConfig(`
version: "1.0"
layout: "grid"
columns: 2
items:
  - id: "empty_cat"
    text: "Empty"
    type: "category"
`),
    ).toThrow(/children/i)
  })

  it('rejects layouts other than grid', () => {
    expect(() =>
      parseConfig(`
version: "1.0"
layout: "list"
columns: 2
items: []
`),
    ).toThrow(/layout/i)
  })

  it('throws on empty input', () => {
    expect(() => parseConfig('')).toThrow()
  })
})
