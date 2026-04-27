import { beforeEach, describe, expect, it } from 'vitest'
import { useGazeStore } from './gazeStore'

beforeEach(() => {
  useGazeStore.setState({
    raw: null,
    smoothed: null,
    currentTargetId: null,
    faceLostMs: 0,
  })
})

describe('gazeStore', () => {
  it('updates raw and smoothed independently', () => {
    useGazeStore.getState().setRaw({ x: 10, y: 20 })
    useGazeStore.getState().setSmoothed({ x: 15, y: 25 })
    const s = useGazeStore.getState()
    expect(s.raw).toEqual({ x: 10, y: 20 })
    expect(s.smoothed).toEqual({ x: 15, y: 25 })
  })

  it('accumulates face-lost ms and resets on seen', () => {
    useGazeStore.getState().markFaceLost(100)
    useGazeStore.getState().markFaceLost(150)
    expect(useGazeStore.getState().faceLostMs).toBe(250)
    useGazeStore.getState().markFaceSeen()
    expect(useGazeStore.getState().faceLostMs).toBe(0)
  })

  it('tracks the current target', () => {
    useGazeStore.getState().setTarget('more')
    expect(useGazeStore.getState().currentTargetId).toBe('more')
    useGazeStore.getState().setTarget(null)
    expect(useGazeStore.getState().currentTargetId).toBeNull()
  })
})
