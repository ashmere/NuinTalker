export interface NormalizedPoint {
  x: number
  y: number
}

export interface GazePoint {
  x: number
  y: number
}

export interface Viewport {
  width: number
  height: number
}

export interface CellRect {
  id: string
  left: number
  top: number
  right: number
  bottom: number
}

export interface DwellState {
  activeId: string | null
  progress: number
  fired: boolean
}
