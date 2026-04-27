import type { CalibrationData, CalibrationSample } from '@/types/calibration'
import { IDENTITY_CALIBRATION } from '@/types/calibration'

export function identityCalibration(): CalibrationData {
  return { ...IDENTITY_CALIBRATION }
}

/**
 * Fits a 2D affine transform that maps `observed` to `target` for the given samples
 * via least squares. The two axes are independent so we solve two 3-parameter
 * systems of normal equations: each yields { coefX, coefY, bias }.
 */
export function fitAffine(samples: CalibrationSample[]): CalibrationData {
  if (samples.length < 3) {
    throw new Error(`fitAffine requires at least 3 samples, got ${samples.length}`)
  }

  let sxx = 0
  let sxy = 0
  let sx = 0
  let syy = 0
  let sy = 0
  let sn = 0

  let sxtx = 0
  let sytx = 0
  let stx = 0
  let sxty = 0
  let syty = 0
  let sty = 0

  for (const { observed, target } of samples) {
    const ox = observed.x
    const oy = observed.y
    sxx += ox * ox
    sxy += ox * oy
    sx += ox
    syy += oy * oy
    sy += oy
    sn += 1

    sxtx += ox * target.x
    sytx += oy * target.x
    stx += target.x

    sxty += ox * target.y
    syty += oy * target.y
    sty += target.y
  }

  // Build the symmetric normal-equation matrix once.
  // Mat:  [sxx sxy sx ] [a]   [sxtx]
  //       [sxy syy sy ] [b] = [sytx]
  //       [sx  sy  sn ] [c]   [stx ]
  const mat: number[][] = [
    [sxx, sxy, sx],
    [sxy, syy, sy],
    [sx, sy, sn],
  ]

  const [a, b, c] = solve3x3(mat, [sxtx, sytx, stx])
  const [d, e, f] = solve3x3(mat, [sxty, syty, sty])

  return { a, b, c, d, e, f }
}

function solve3x3(matrix: number[][], rhs: number[]): [number, number, number] {
  // Augmented matrix
  const m = matrix.map((row, i) => [...row, rhs[i]!])
  // Gaussian elimination with partial pivoting
  for (let i = 0; i < 3; i += 1) {
    let pivotRow = i
    for (let r = i + 1; r < 3; r += 1) {
      if (Math.abs(m[r]![i]!) > Math.abs(m[pivotRow]![i]!)) pivotRow = r
    }
    if (pivotRow !== i) {
      const tmp = m[i]!
      m[i] = m[pivotRow]!
      m[pivotRow] = tmp
    }
    const pivot = m[i]![i]!
    if (Math.abs(pivot) < 1e-12) {
      throw new Error('fitAffine: matrix is singular (degenerate sample distribution)')
    }
    for (let r = i + 1; r < 3; r += 1) {
      const factor = m[r]![i]! / pivot
      for (let c = i; c < 4; c += 1) {
        m[r]![c] = m[r]![c]! - factor * m[i]![c]!
      }
    }
  }
  // Back substitution
  const x: number[] = [0, 0, 0]
  for (let i = 2; i >= 0; i -= 1) {
    let s = m[i]![3]!
    for (let j = i + 1; j < 3; j += 1) {
      s -= m[i]![j]! * x[j]!
    }
    x[i] = s / m[i]![i]!
  }
  return [x[0]!, x[1]!, x[2]!]
}
