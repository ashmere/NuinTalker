import { FaceLandmarker, FilesetResolver } from '@mediapipe/tasks-vision'
import type { FaceLandmarkerResult } from '@mediapipe/tasks-vision'
import { asAppPath } from '@/utils/path'

const WASM_URL = asAppPath('/wasm').replace(/\/$/, '')
const MODEL_URL = asAppPath('/models/face_landmarker.task')

let cached: FaceLandmarker | null = null
let pending: Promise<FaceLandmarker> | null = null

export async function initFaceLandmarker(): Promise<FaceLandmarker> {
  if (cached) return cached
  if (pending) return pending

  pending = (async () => {
    const fileset = await FilesetResolver.forVisionTasks(WASM_URL)
    const fl = await FaceLandmarker.createFromOptions(fileset, {
      baseOptions: {
        modelAssetPath: MODEL_URL,
        delegate: 'GPU',
      },
      runningMode: 'VIDEO',
      numFaces: 1,
      outputFaceBlendshapes: false,
      // Needed: we read head pitch from the transformation matrix and use it
      // as the primary vertical gaze signal.
      outputFacialTransformationMatrixes: true,
    })
    cached = fl
    return fl
  })()

  try {
    return await pending
  } finally {
    pending = null
  }
}

export function detectForVideo(
  fl: FaceLandmarker,
  video: HTMLVideoElement,
  timestampMs: number,
): FaceLandmarkerResult {
  return fl.detectForVideo(video, timestampMs)
}

export function dispose(): void {
  cached?.close()
  cached = null
}
