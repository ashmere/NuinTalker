import { describe, expect, it } from 'vitest'
import { applyCalibration } from './gazePipeline'
import { fitAffine, identityCalibration } from './calibration'
import type { CalibrationData, CalibrationSample } from '@/types/calibration'

const NINE_POINT_TARGETS = [
  { x: 0.1, y: 0.1 },
  { x: 0.5, y: 0.1 },
  { x: 0.9, y: 0.1 },
  { x: 0.1, y: 0.5 },
  { x: 0.5, y: 0.5 },
  { x: 0.9, y: 0.5 },
  { x: 0.1, y: 0.9 },
  { x: 0.5, y: 0.9 },
  { x: 0.9, y: 0.9 },
]

function applyKnown(transform: CalibrationData, p: { x: number; y: number }) {
  return {
    x: transform.a * p.x + transform.b * p.y + transform.c,
    y: transform.d * p.x + transform.e * p.y + transform.f,
  }
}

describe('calibration.identityCalibration', () => {
  it('returns the identity transform', () => {
    const id = identityCalibration()
    expect(id.a).toBe(1)
    expect(id.e).toBe(1)
    expect(id.b).toBe(0)
    expect(id.c).toBe(0)
    expect(id.d).toBe(0)
    expect(id.f).toBe(0)
  })
})

describe('calibration.fitAffine', () => {
  it('recovers a known affine from 9 noiseless samples', () => {
    const known: CalibrationData = { a: 1.05, b: 0.02, c: -0.01, d: 0.01, e: 0.97, f: 0.03 }
    const samples: CalibrationSample[] = NINE_POINT_TARGETS.map((target) => ({
      target,
      observed: applyKnown(known, target),
    }))
    // Fit maps observed -> target, so the inverse of `known`.
    const fitted = fitAffine(samples)
    samples.forEach((s) => {
      const out = applyCalibration(s.observed, fitted)
      expect(out.x).toBeCloseTo(s.target.x, 5)
      expect(out.y).toBeCloseTo(s.target.y, 5)
    })
  })

  it('throws when fewer than 3 samples are supplied', () => {
    expect(() => fitAffine([])).toThrow()
    expect(() =>
      fitAffine([
        { observed: { x: 0, y: 0 }, target: { x: 0, y: 0 } },
        { observed: { x: 1, y: 0 }, target: { x: 1, y: 0 } },
      ]),
    ).toThrow()
  })

  it('returns identity when observed equals target on all 9 points', () => {
    const samples: CalibrationSample[] = NINE_POINT_TARGETS.map((target) => ({
      target,
      observed: target,
    }))
    const fitted = fitAffine(samples)
    expect(fitted.a).toBeCloseTo(1, 5)
    expect(fitted.e).toBeCloseTo(1, 5)
    expect(fitted.b).toBeCloseTo(0, 5)
    expect(fitted.c).toBeCloseTo(0, 5)
    expect(fitted.d).toBeCloseTo(0, 5)
    expect(fitted.f).toBeCloseTo(0, 5)
  })
})
