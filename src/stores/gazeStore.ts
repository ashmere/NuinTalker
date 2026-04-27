import { create } from 'zustand'
import type { GazePoint } from '@/types/gaze'

interface GazeState {
  raw: GazePoint | null
  smoothed: GazePoint | null
  currentTargetId: string | null
  faceLostMs: number
  setRaw(point: GazePoint | null): void
  setSmoothed(point: GazePoint | null): void
  setTarget(id: string | null): void
  markFaceSeen(): void
  markFaceLost(deltaMs: number): void
}

export const useGazeStore = create<GazeState>((set) => ({
  raw: null,
  smoothed: null,
  currentTargetId: null,
  faceLostMs: 0,
  setRaw: (point) => set({ raw: point }),
  setSmoothed: (point) => set({ smoothed: point }),
  setTarget: (id) => set({ currentTargetId: id }),
  markFaceSeen: () => set({ faceLostMs: 0 }),
  markFaceLost: (deltaMs) => set((s) => ({ faceLostMs: s.faceLostMs + Math.max(0, deltaMs) })),
}))
