import { cpSync, existsSync, mkdirSync, statSync } from 'node:fs'
import { writeFile } from 'node:fs/promises'
import { dirname, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

const here = dirname(fileURLToPath(import.meta.url))
const root = resolve(here, '..')

// 1. Copy the MediaPipe wasm runtime out of node_modules into public/wasm so
//    the SW can precache it. Idempotent.
const wasmSrc = resolve(root, 'node_modules/@mediapipe/tasks-vision/wasm')
const wasmDst = resolve(root, 'public/wasm')
if (existsSync(wasmSrc)) {
  mkdirSync(wasmDst, { recursive: true })
  cpSync(wasmSrc, wasmDst, { recursive: true })
  console.log(`MediaPipe wasm → ${wasmDst}`)
} else {
  console.log(`(skipped wasm copy: ${wasmSrc} not present)`)
}

// 2. Download the FaceLandmarker model file if not already present. This is
//    ~3.6 MB and stable across builds — we don't commit it, but every dev /
//    CI run needs it. Idempotent: skip if a non-empty file already exists.
const modelDst = resolve(root, 'public/models/face_landmarker.task')
const modelUrl =
  'https://storage.googleapis.com/mediapipe-models/face_landmarker/face_landmarker/float16/latest/face_landmarker.task'

if (existsSync(modelDst) && statSync(modelDst).size > 0) {
  console.log(`MediaPipe model already present at ${modelDst}`)
} else {
  console.log(`Downloading MediaPipe model from ${modelUrl} …`)
  mkdirSync(dirname(modelDst), { recursive: true })
  const res = await fetch(modelUrl)
  if (!res.ok) {
    throw new Error(`Failed to download model: HTTP ${res.status}`)
  }
  const buf = Buffer.from(await res.arrayBuffer())
  await writeFile(modelDst, buf)
  console.log(`MediaPipe model → ${modelDst} (${(buf.length / 1024 / 1024).toFixed(1)} MB)`)
}
