import type { NormalizedPoint } from './gaze'

export interface CalibrationSample {
  observed: NormalizedPoint
  target: NormalizedPoint
}

export interface CalibrationData {
  a: number
  b: number
  c: number
  d: number
  e: number
  f: number
}

export const IDENTITY_CALIBRATION: CalibrationData = {
  a: 1,
  b: 0,
  c: 0,
  d: 0,
  e: 1,
  f: 0,
}
