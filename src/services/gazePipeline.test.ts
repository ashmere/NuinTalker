import { describe, expect, it } from 'vitest'
import {
  applyCalibration,
  headPitchFromMatrix,
  headYawFromMatrix,
  irisToNormalized,
  normalizedToScreen,
} from './gazePipeline'
import { IDENTITY_CALIBRATION } from '@/types/calibration'
import type { CalibrationData } from '@/types/calibration'
import type { FaceLandmark } from './gazePipeline'

function lm(x: number, y: number): FaceLandmark {
  return { x, y, z: 0 }
}

function blank(n: number): FaceLandmark[] {
  return Array.from({ length: n }, () => lm(0, 0))
}

interface EyeFixture {
  leftEyeOuter: FaceLandmark
  leftEyeInner: FaceLandmark
  rightEyeInner: FaceLandmark
  rightEyeOuter: FaceLandmark
  leftEyeTop: FaceLandmark
  leftEyeBottom: FaceLandmark
  rightEyeTop: FaceLandmark
  rightEyeBottom: FaceLandmark
  leftIris: FaceLandmark
  rightIris: FaceLandmark
}

function buildLandmarks(opts: EyeFixture): FaceLandmark[] {
  const lms = blank(478)
  // MediaPipe FaceLandmarker indices used by the gaze pipeline.
  lms[33] = opts.leftEyeOuter
  lms[133] = opts.leftEyeInner
  lms[362] = opts.rightEyeInner
  lms[263] = opts.rightEyeOuter
  lms[159] = opts.leftEyeTop
  lms[145] = opts.leftEyeBottom
  lms[386] = opts.rightEyeTop
  lms[374] = opts.rightEyeBottom
  lms[468] = opts.leftIris
  lms[473] = opts.rightIris
  return lms
}

const CENTRED: EyeFixture = {
  leftEyeOuter: lm(0.3, 0.4),
  leftEyeInner: lm(0.4, 0.4),
  rightEyeInner: lm(0.6, 0.4),
  rightEyeOuter: lm(0.7, 0.4),
  leftEyeTop: lm(0.35, 0.39),
  leftEyeBottom: lm(0.35, 0.41),
  rightEyeTop: lm(0.65, 0.39),
  rightEyeBottom: lm(0.65, 0.41),
  leftIris: lm(0.35, 0.4),
  rightIris: lm(0.65, 0.4),
}

describe('gazePipeline.irisToNormalized', () => {
  it('returns the screen centre when both irises sit at the eye centres', () => {
    const point = irisToNormalized(buildLandmarks(CENTRED))
    expect(point.x).toBeCloseTo(0.5, 5)
    expect(point.y).toBeCloseTo(0.5, 5)
  })

  it('inverts image-x: irises moving image-right (user looking left) → gaze x decreases', () => {
    const baseline = irisToNormalized(buildLandmarks(CENTRED))
    const shifted: EyeFixture = {
      ...CENTRED,
      leftIris: lm(0.39, 0.4),
      rightIris: lm(0.69, 0.4),
    }
    const out = irisToNormalized(buildLandmarks(shifted))
    expect(out.x).toBeLessThan(baseline.x)
  })

  it('inverts image-y: irises shifting image-down (user looking up) → gaze y decreases', () => {
    const baseline = irisToNormalized(buildLandmarks(CENTRED))
    const shifted: EyeFixture = {
      ...CENTRED,
      leftIris: lm(0.35, 0.408),
      rightIris: lm(0.65, 0.408),
    }
    const out = irisToNormalized(buildLandmarks(shifted))
    expect(out.y).toBeLessThan(baseline.y)
  })

  it('clamps outputs to [0, 1]', () => {
    const extreme: EyeFixture = {
      ...CENTRED,
      leftIris: lm(0.5, 0.4), // way past inner corner
      rightIris: lm(0.8, 0.4), // way past outer corner
    }
    const out = irisToNormalized(buildLandmarks(extreme))
    expect(out.x).toBeGreaterThanOrEqual(0)
    expect(out.x).toBeLessThanOrEqual(1)
    expect(out.y).toBeGreaterThanOrEqual(0)
    expect(out.y).toBeLessThanOrEqual(1)
  })

  it('throws when given fewer than 478 landmarks', () => {
    expect(() => irisToNormalized(blank(100))).toThrow()
  })
})

describe('gazePipeline.headPitchFromMatrix', () => {
  function rotationXMatrix(thetaRad: number): number[] {
    // Column-major 4x4 rotation around X by theta.
    // Rotation X = [[1, 0, 0], [0, cosT, -sinT], [0, sinT, cosT]]
    const c = Math.cos(thetaRad)
    const s = Math.sin(thetaRad)
    // Column 0: [1, 0, 0, 0]; Column 1: [0, c, s, 0]; Column 2: [0, -s, c, 0]; Column 3: [0,0,0,1]
    return [1, 0, 0, 0, 0, c, s, 0, 0, -s, c, 0, 0, 0, 0, 1]
  }

  it('extracts ~0 pitch from the identity matrix', () => {
    const id = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]
    expect(headPitchFromMatrix(id)).toBeCloseTo(0, 5)
  })

  it('recovers a known +0.2 rad pitch', () => {
    const m = rotationXMatrix(0.2)
    expect(headPitchFromMatrix(m)).toBeCloseTo(0.2, 5)
  })

  it('recovers a known -0.3 rad pitch', () => {
    const m = rotationXMatrix(-0.3)
    expect(headPitchFromMatrix(m)).toBeCloseTo(-0.3, 5)
  })

  it('returns 0 on a too-short matrix', () => {
    expect(headPitchFromMatrix([1, 0, 0])).toBe(0)
  })
})

describe('gazePipeline.headYawFromMatrix', () => {
  function rotationYMatrix(thetaRad: number): number[] {
    // Column-major 4x4 rotation around Y by theta:
    // [[c, 0, s, 0], [0, 1, 0, 0], [-s, 0, c, 0], [0, 0, 0, 1]]
    const c = Math.cos(thetaRad)
    const s = Math.sin(thetaRad)
    return [c, 0, -s, 0, 0, 1, 0, 0, s, 0, c, 0, 0, 0, 0, 1]
  }

  it('extracts ~0 yaw from the identity matrix', () => {
    const id = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]
    expect(headYawFromMatrix(id)).toBeCloseTo(0, 5)
  })

  it('recovers a known +0.4 rad yaw', () => {
    const m = rotationYMatrix(0.4)
    expect(headYawFromMatrix(m)).toBeCloseTo(0.4, 5)
  })

  it('returns 0 on a too-short matrix', () => {
    expect(headYawFromMatrix([1, 0, 0])).toBe(0)
  })
})

describe('gazePipeline.irisToNormalized with head pose', () => {
  const CENTRED_LMS = (() => {
    const baseFixture: EyeFixture = {
      leftEyeOuter: lm(0.3, 0.4),
      leftEyeInner: lm(0.4, 0.4),
      rightEyeInner: lm(0.6, 0.4),
      rightEyeOuter: lm(0.7, 0.4),
      leftEyeTop: lm(0.35, 0.39),
      leftEyeBottom: lm(0.35, 0.41),
      rightEyeTop: lm(0.65, 0.39),
      rightEyeBottom: lm(0.65, 0.41),
      leftIris: lm(0.35, 0.4),
      rightIris: lm(0.65, 0.4),
    }
    return buildLandmarks(baseFixture)
  })()

  // MediaPipe's transformation-matrix pitch is empirically sign-flipped:
  // tilting the head UP yields NEGATIVE pitch; tilting DOWN yields POSITIVE.
  it('negative pitch (= head tilted up per MediaPipe convention) produces a smaller y', () => {
    const baseline = irisToNormalized(CENTRED_LMS, 0)
    const tiltedUp = irisToNormalized(CENTRED_LMS, -0.2)
    expect(tiltedUp.y).toBeLessThan(baseline.y)
  })

  it('positive pitch (= head tilted down per MediaPipe convention) produces a larger y', () => {
    const baseline = irisToNormalized(CENTRED_LMS, 0)
    const tiltedDown = irisToNormalized(CENTRED_LMS, 0.2)
    expect(tiltedDown.y).toBeGreaterThan(baseline.y)
  })

  it('with no pitch supplied, behaves like the iris-only path', () => {
    const a = irisToNormalized(CENTRED_LMS)
    const b = irisToNormalized(CENTRED_LMS, 0)
    expect(a.y).toBeCloseTo(b.y, 5)
  })

  // MediaPipe yaw is empirically sign-flipped, same as pitch. With the flip
  // applied in the pipeline, the user-facing behaviour is: positive yaw input
  // (= head turned LEFT per MediaPipe convention) → cursor moves LEFT.
  it('positive yaw (= head turned left per MediaPipe convention) produces a smaller x', () => {
    const baseline = irisToNormalized(CENTRED_LMS, 0, 0)
    const turned = irisToNormalized(CENTRED_LMS, 0, 0.2)
    expect(turned.x).toBeLessThan(baseline.x)
  })

  it('negative yaw (= head turned right per MediaPipe convention) produces a larger x', () => {
    const baseline = irisToNormalized(CENTRED_LMS, 0, 0)
    const turned = irisToNormalized(CENTRED_LMS, 0, -0.2)
    expect(turned.x).toBeGreaterThan(baseline.x)
  })
})

describe('gazePipeline.normalizedToScreen', () => {
  it('maps (0.5, 0.5) to the viewport centre', () => {
    const out = normalizedToScreen({ x: 0.5, y: 0.5 }, { width: 1000, height: 800 })
    expect(out.x).toBeCloseTo(500)
    expect(out.y).toBeCloseTo(400)
  })

  it('clamps to viewport bounds', () => {
    const out = normalizedToScreen({ x: 1.4, y: -0.2 }, { width: 800, height: 600 })
    expect(out.x).toBeLessThanOrEqual(800)
    expect(out.y).toBeGreaterThanOrEqual(0)
  })
})

describe('gazePipeline.applyCalibration', () => {
  it('identity calibration is a no-op', () => {
    const out = applyCalibration({ x: 0.42, y: 0.73 }, IDENTITY_CALIBRATION)
    expect(out.x).toBeCloseTo(0.42)
    expect(out.y).toBeCloseTo(0.73)
  })

  it('applies an affine 2D transform', () => {
    const cal: CalibrationData = { a: 2, b: 0, c: 0.1, d: 0, e: 1, f: -0.05 }
    const out = applyCalibration({ x: 0.3, y: 0.4 }, cal)
    expect(out.x).toBeCloseTo(0.3 * 2 + 0.4 * 0 + 0.1)
    expect(out.y).toBeCloseTo(0.3 * 0 + 0.4 * 1 - 0.05)
  })
})
