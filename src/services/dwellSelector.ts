import type { CellRect, DwellState, GazePoint } from '@/types/gaze'

export interface DwellConfig {
  dwellMs: number
  jitterTolerancePx: number
  exitGraceMs: number
  cooldownMs: number
}

interface DwellInternal {
  activeId: string | null
  startedAt: number
  lastInsideAt: number
  cooldownUntil: number
}

export interface DwellSelector {
  update(now: number, gaze: GazePoint, rects: CellRect[]): DwellState
  reset(): void
}

function rectContains(rect: CellRect, gaze: GazePoint, tolerance: number): boolean {
  return (
    gaze.x >= rect.left - tolerance &&
    gaze.x <= rect.right + tolerance &&
    gaze.y >= rect.top - tolerance &&
    gaze.y <= rect.bottom + tolerance
  )
}

function pickRect(gaze: GazePoint, rects: CellRect[], tolerance: number): CellRect | null {
  for (const rect of rects) {
    if (rectContains(rect, gaze, tolerance)) return rect
  }
  return null
}

export function createDwellSelector(config: DwellConfig): DwellSelector {
  const state: DwellInternal = {
    activeId: null,
    startedAt: 0,
    lastInsideAt: 0,
    cooldownUntil: 0,
  }

  function reset() {
    state.activeId = null
    state.startedAt = 0
    state.lastInsideAt = 0
  }

  return {
    update(now, gaze, rects) {
      if (now < state.cooldownUntil) {
        return { activeId: null, progress: 0, fired: false }
      }

      const hit = pickRect(gaze, rects, config.jitterTolerancePx)

      if (!hit) {
        if (state.activeId !== null && now - state.lastInsideAt > config.exitGraceMs) {
          reset()
        }
        return { activeId: null, progress: 0, fired: false }
      }

      if (state.activeId !== hit.id) {
        state.activeId = hit.id
        state.startedAt = now
        state.lastInsideAt = now
        return { activeId: hit.id, progress: 0, fired: false }
      }

      state.lastInsideAt = now
      const elapsed = now - state.startedAt
      if (elapsed >= config.dwellMs) {
        const fired = hit.id
        state.cooldownUntil = now + config.cooldownMs
        reset()
        return { activeId: fired, progress: 1, fired: true }
      }
      return {
        activeId: hit.id,
        progress: elapsed / config.dwellMs,
        fired: false,
      }
    },
    reset,
  }
}
