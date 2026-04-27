import { describe, expect, it } from 'vitest'
import { createDwellSelector } from './dwellSelector'
import type { CellRect } from '@/types/gaze'

const RECTS: CellRect[] = [
  { id: 'a', left: 0, top: 0, right: 100, bottom: 100 },
  { id: 'b', left: 200, top: 0, right: 300, bottom: 100 },
]

describe('createDwellSelector', () => {
  it('fires once after dwellMs of continuous gaze on a cell', () => {
    const sel = createDwellSelector({
      dwellMs: 800,
      jitterTolerancePx: 10,
      exitGraceMs: 150,
      cooldownMs: 600,
    })
    let fired = 0
    const out1 = sel.update(0, { x: 50, y: 50 }, RECTS)
    expect(out1.activeId).toBe('a')
    expect(out1.progress).toBe(0)
    expect(out1.fired).toBe(false)

    const mid = sel.update(400, { x: 50, y: 50 }, RECTS)
    expect(mid.progress).toBeCloseTo(0.5, 5)
    expect(mid.fired).toBe(false)

    const fire = sel.update(820, { x: 50, y: 50 }, RECTS)
    if (fire.fired) fired += 1
    expect(fired).toBe(1)
    expect(fire.activeId).toBe('a')
  })

  it('does not fire twice during the same dwell', () => {
    const sel = createDwellSelector({
      dwellMs: 800,
      jitterTolerancePx: 10,
      exitGraceMs: 150,
      cooldownMs: 600,
    })
    sel.update(0, { x: 50, y: 50 }, RECTS)
    sel.update(820, { x: 50, y: 50 }, RECTS)
    const again = sel.update(900, { x: 50, y: 50 }, RECTS)
    expect(again.fired).toBe(false)
  })

  it('treats jitter inside tolerance as still-inside', () => {
    const sel = createDwellSelector({
      dwellMs: 400,
      jitterTolerancePx: 20,
      exitGraceMs: 200,
      cooldownMs: 600,
    })
    sel.update(0, { x: 50, y: 50 }, RECTS)
    // outside the cell rect by 5 px; within jitter tolerance of 20 px
    const jittered = sel.update(200, { x: 105, y: 95 }, RECTS)
    expect(jittered.activeId).toBe('a')
    expect(jittered.progress).toBeGreaterThan(0)
  })

  it('does not reset on a brief exit shorter than exitGraceMs', () => {
    const sel = createDwellSelector({
      dwellMs: 1000,
      jitterTolerancePx: 5,
      exitGraceMs: 200,
      cooldownMs: 600,
    })
    sel.update(0, { x: 50, y: 50 }, RECTS)
    sel.update(500, { x: 50, y: 50 }, RECTS) // 50% progress
    // Very far away — outside jitter tolerance — but only briefly
    const dip = sel.update(600, { x: 1000, y: 1000 }, RECTS)
    expect(dip.activeId).toBeNull()
    const back = sel.update(650, { x: 50, y: 50 }, RECTS)
    expect(back.activeId).toBe('a')
    expect(back.progress).toBeGreaterThan(0.4)
  })

  it('resets after a long exit greater than exitGraceMs', () => {
    const sel = createDwellSelector({
      dwellMs: 1000,
      jitterTolerancePx: 5,
      exitGraceMs: 100,
      cooldownMs: 600,
    })
    sel.update(0, { x: 50, y: 50 }, RECTS)
    sel.update(500, { x: 50, y: 50 }, RECTS)
    sel.update(700, { x: 1000, y: 1000 }, RECTS) // 200 ms outside > 100 ms grace
    const back = sel.update(900, { x: 50, y: 50 }, RECTS)
    expect(back.activeId).toBe('a')
    expect(back.progress).toBeCloseTo(0, 5)
  })

  it('locks for cooldownMs after a fire', () => {
    const sel = createDwellSelector({
      dwellMs: 200,
      jitterTolerancePx: 5,
      exitGraceMs: 50,
      cooldownMs: 500,
    })
    sel.update(0, { x: 50, y: 50 }, RECTS)
    sel.update(220, { x: 50, y: 50 }, RECTS) // fires
    const locked = sel.update(400, { x: 50, y: 50 }, RECTS)
    expect(locked.fired).toBe(false)
    expect(locked.progress).toBe(0)
    sel.update(800, { x: 50, y: 50 }, RECTS) // cooldown over, dwell restarts at 0
    const accumulated = sel.update(900, { x: 50, y: 50 }, RECTS)
    expect(accumulated.progress).toBeGreaterThan(0)
  })

  it('switches active cell when gaze moves to a new rect', () => {
    const sel = createDwellSelector({
      dwellMs: 800,
      jitterTolerancePx: 5,
      exitGraceMs: 50,
      cooldownMs: 600,
    })
    sel.update(0, { x: 50, y: 50 }, RECTS)
    sel.update(300, { x: 50, y: 50 }, RECTS)
    const switched = sel.update(500, { x: 250, y: 50 }, RECTS)
    expect(switched.activeId).toBe('b')
    expect(switched.progress).toBeCloseTo(0, 5)
  })
})
