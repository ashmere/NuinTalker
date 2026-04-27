import type { CalibrationData } from '@/types/calibration'
import type { GazePoint, NormalizedPoint, Viewport } from '@/types/gaze'

export interface FaceLandmark {
  x: number
  y: number
  z: number
}

// MediaPipe FaceLandmarker indices. We deliberately use only the eye corners
// (not the lid landmarks) for the iris reference: lids move WITH the iris when
// looking up/down, partially cancelling the gaze signal. Corners are stable.
const LEFT_EYE_OUTER = 33
const LEFT_EYE_INNER = 133
const RIGHT_EYE_INNER = 362
const RIGHT_EYE_OUTER = 263
const LEFT_IRIS_CENTER = 468
const RIGHT_IRIS_CENTER = 473

const REQUIRED_LANDMARKS = 478

// Per-axis gain. Iris travels a small fraction of the eye bbox; we amplify so a
// natural look from one screen edge to the other actually reaches the edge.
// Both axes are now head-pose dominant for the target user population (kids
// who naturally turn their head): iris-within-eye contributes a small fine-
// adjustment, head pitch (Y) and yaw (X) contribute the gross motion.
//
// Iris-Y gain is intentionally LOW. With the corner-only reference, the iris-Y
// signal can disagree with head pitch (iris and pitch encode different things
// about where the user is looking) — too much iris-Y gain fights the dominant
// pitch contribution and feels like inverted Y to the user. Keep this small;
// pitch does the work.
const GAIN_X = 1.5
const GAIN_Y = 1.0
// Head pose (radians) → screen-space contribution. The "right" gain is
// per-user — a 9-point calibration replaces these with a fitted affine. With
// calibration in play, gain ~2.0 is plenty; bumping further over-amplifies and
// makes the cursor jumpy at the edges (Mat reported this directly). 2.0 was
// the working baseline before calibration existed; it remains the working
// baseline now that calibration does the per-user reach work.
const PITCH_GAIN_Y = 2.0
const YAW_GAIN_X = 2.0

function clamp(value: number, lo: number, hi: number): number {
  if (value < lo) return lo
  if (value > hi) return hi
  return value
}

function eyeOffsetFromCorners(
  iris: FaceLandmark,
  outerCorner: FaceLandmark,
  innerCorner: FaceLandmark,
): { x: number; y: number } {
  // Reference is the midpoint of the eye corners — stable under gaze (corners
  // don't drift with iris motion). Normalise both axes by eye width
  // (corner-to-corner) so the result is invariant to head distance from the
  // camera. Eye width is also a stable quantity; eye height isn't (lids move).
  const cx = (outerCorner.x + innerCorner.x) / 2
  const cy = (outerCorner.y + innerCorner.y) / 2
  const eyeWidth = Math.max(1e-4, Math.abs(innerCorner.x - outerCorner.x))
  return {
    x: (iris.x - cx) / eyeWidth,
    y: (iris.y - cy) / eyeWidth,
  }
}

/**
 * Extracts head pitch (rotation around the X axis, in radians) from a 4×4
 * facial-transformation matrix as produced by MediaPipe FaceLandmarker.
 * The matrix is in column-major order; column-major element (row r, col c) is
 * data[r + c*4]. Pitch is asin(-R[1][2]) for an XYZ Tait-Bryan ordering. Note:
 * MediaPipe's pitch sign is empirically sign-flipped from a textbook
 * derivation when the head tilts up — see the comment in `irisToNormalized`.
 */
export function headPitchFromMatrix(matrixData: Float32Array | number[]): number {
  if (matrixData.length < 16) return 0
  const r12 = matrixData[1 + 2 * 4]!
  const clamped = Math.max(-1, Math.min(1, -r12))
  return Math.asin(clamped)
}

/**
 * Extracts head yaw (rotation around the Y axis, in radians) from a 4×4
 * facial-transformation matrix as produced by MediaPipe FaceLandmarker.
 * Yaw under XYZ Tait-Bryan is `atan2(R[0][2], R[2][2])`. Like pitch, the
 * empirical sign convention may differ from a textbook derivation; see the
 * comment in `irisToNormalized`.
 */
export function headYawFromMatrix(matrixData: Float32Array | number[]): number {
  if (matrixData.length < 16) return 0
  const r02 = matrixData[0 + 2 * 4]!
  const r22 = matrixData[2 + 2 * 4]!
  return Math.atan2(r02, r22)
}

export function irisToNormalized(
  landmarks: FaceLandmark[],
  headPitchRad?: number,
  headYawRad?: number,
): NormalizedPoint {
  if (landmarks.length < REQUIRED_LANDMARKS) {
    throw new Error(
      `irisToNormalized requires ${REQUIRED_LANDMARKS} landmarks, got ${landmarks.length}`,
    )
  }
  const leftIris = landmarks[LEFT_IRIS_CENTER]!
  const rightIris = landmarks[RIGHT_IRIS_CENTER]!
  const leftOuter = landmarks[LEFT_EYE_OUTER]!
  const leftInner = landmarks[LEFT_EYE_INNER]!
  const rightInner = landmarks[RIGHT_EYE_INNER]!
  const rightOuter = landmarks[RIGHT_EYE_OUTER]!

  const leftOff = eyeOffsetFromCorners(leftIris, leftOuter, leftInner)
  const rightOff = eyeOffsetFromCorners(rightIris, rightInner, rightOuter)

  // Average the two eyes; the camera mirroring means a rightward look produces
  // a positive offX for both eyes once we orient corners consistently.
  const offX = (leftOff.x + rightOff.x) / 2
  const offY = (leftOff.y + rightOff.y) / 2

  // Map [-0.5, 0.5] eye-space to [0, 1] screen-space, with per-axis gain.
  //
  // X is flipped: webcams produce unmirrored frames, so a user looking RIGHT
  // produces a NEGATIVE iris-x offset in the image. We invert here so the
  // cursor follows the user's gaze direction in screen space.
  //
  // Y is also flipped: empirically (verified on a laptop with the standard
  // top-of-bezel webcam), the iris-vs-lid-centre signal is sign-inverted from
  // a naive image-y interpretation. This is partly because the lid centre
  // tracks the iris when looking up/down, partly because typical screen
  // viewing has the eyes already deflected from the "neutral" position the
  // landmarks model assumes.
  // Horizontal signal: small iris-within-eye contribution PLUS dominant head-
  // yaw contribution. Both terms are empirically sign-flipped from a textbook
  // derivation (see the meta-lesson in memory: every signed MediaPipe axis was
  // inverted in this project). Verified on a top-bezel laptop webcam: turning
  // the head right shifts the cursor right with this sign.
  const yawContribution = headYawRad === undefined ? 0 : -headYawRad * YAW_GAIN_X
  const x = clamp(0.5 - offX * GAIN_X + yawContribution, 0, 1)
  // Vertical signal: small iris-within-eye contribution PLUS dominant head-
  // pitch contribution. MediaPipe's transformation-matrix pitch is empirically
  // sign-flipped from a standard XYZ Tait-Bryan derivation when the head tilts
  // up: tilting the head up (chin lifting) produces a NEGATIVE pitch out of
  // headPitchFromMatrix(). We add +pitch (not -pitch) so that a head-up tilt
  // (negative pitch) shifts the cursor UP (smaller y).
  const pitchContribution = headPitchRad === undefined ? 0 : headPitchRad * PITCH_GAIN_Y
  const y = clamp(0.5 - offY * GAIN_Y + pitchContribution, 0, 1)

  return { x, y }
}

export function applyCalibration(p: NormalizedPoint, cal: CalibrationData): NormalizedPoint {
  return {
    x: cal.a * p.x + cal.b * p.y + cal.c,
    y: cal.d * p.x + cal.e * p.y + cal.f,
  }
}

export function normalizedToScreen(p: NormalizedPoint, viewport: Viewport): GazePoint {
  return {
    x: clamp(p.x * viewport.width, 0, viewport.width),
    y: clamp(p.y * viewport.height, 0, viewport.height),
  }
}
