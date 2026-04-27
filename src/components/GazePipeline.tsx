import { useEffect, useRef } from 'react'
import { useGazeStore } from '@/stores/gazeStore'
import { useSettingsStore } from '@/stores/settingsStore'
import { detectForVideo, initFaceLandmarker } from '@/services/faceLandmarker'
import {
  applyCalibration,
  headPitchFromMatrix,
  headYawFromMatrix,
  irisToNormalized,
  normalizedToScreen,
} from '@/services/gazePipeline'
import { createOneEuro2D } from '@/services/oneEuroFilter'
import { getCalibration } from '@/services/persistence'
import type { CalibrationData } from '@/types/calibration'
import { IDENTITY_CALIBRATION } from '@/types/calibration'
import type { GazePoint } from '@/types/gaze'
import type { FaceLandmarker } from '@mediapipe/tasks-vision'

interface NuintalkerTestApi {
  __nuintalker_pushGaze?: (x: number, y: number) => void
}

/**
 * Top-level component that owns the camera, MediaPipe FaceLandmarker, and the
 * per-frame loop that updates `gazeStore`. Mounted in App so every route
 * (Home, Calibration, Settings, Onboarding) sees a live gaze stream.
 */
export function GazePipeline() {
  const cameraDeviceId = useSettingsStore((s) => s.settings.cameraDeviceId)
  const videoRef = useRef<HTMLVideoElement | null>(null)
  const flRef = useRef<FaceLandmarker | null>(null)
  const calibrationRef = useRef<CalibrationData>(IDENTITY_CALIBRATION)
  const rafRef = useRef<number | null>(null)

  useEffect(() => {
    void getCalibration().then((c) => {
      calibrationRef.current = c
    })
  }, [])

  useEffect(() => {
    let stopped = false
    // One-Euro filter tuning. minCutoff = stationary smoothing baseline; beta
    // = how aggressively cutoff rises with velocity. minCutoff=1.0 was the
    // earlier working baseline; dropping to 0.5 made the cursor jump *more*
    // in practice (probably because beta=0.7 means the velocity-driven term
    // dominates more readily when the floor is lower, causing oscillation).
    // Keep the floor at 1.0 unless a different remedy for jitter is found.
    const filter = createOneEuro2D({ minCutoff: 1, beta: 0.7, dCutoff: 1 })
    let lastGazeFromTest: GazePoint | null = null
    const testApi: NuintalkerTestApi = window as unknown as NuintalkerTestApi
    if (import.meta.env.MODE === 'test' || import.meta.env.MODE === 'e2e' || import.meta.env.DEV) {
      testApi.__nuintalker_pushGaze = (x: number, y: number) => {
        lastGazeFromTest = { x, y }
      }
    }
    let lastFrameTs = 0

    function frame(ts: number) {
      if (stopped) return
      if (document.visibilityState === 'hidden') {
        rafRef.current = requestAnimationFrame(frame)
        return
      }

      if (lastGazeFromTest) {
        useGazeStore.getState().setSmoothed(lastGazeFromTest)
        useGazeStore.getState().markFaceSeen()
      } else if (videoRef.current && flRef.current && videoRef.current.readyState >= 2) {
        try {
          const result = detectForVideo(flRef.current, videoRef.current, ts)
          const lms = result.faceLandmarks?.[0]
          if (lms && lms.length >= 478) {
            const matrix = result.facialTransformationMatrixes?.[0]
            const pitch = matrix ? headPitchFromMatrix(matrix.data) : undefined
            const yaw = matrix ? headYawFromMatrix(matrix.data) : undefined
            const norm = irisToNormalized(lms, pitch, yaw)
            const calibrated = applyCalibration(norm, calibrationRef.current)
            const screen = normalizedToScreen(calibrated, {
              width: window.innerWidth,
              height: window.innerHeight,
            })
            const smoothed = filter.filter(screen, ts)
            useGazeStore.getState().setRaw(screen)
            useGazeStore.getState().setSmoothed(smoothed)
            useGazeStore.getState().markFaceSeen()
          } else {
            const dt = lastFrameTs ? ts - lastFrameTs : 16
            useGazeStore.getState().markFaceLost(dt)
          }
        } catch {
          const dt = lastFrameTs ? ts - lastFrameTs : 16
          useGazeStore.getState().markFaceLost(dt)
        }
      }

      lastFrameTs = ts
      rafRef.current = requestAnimationFrame(frame)
    }

    rafRef.current = requestAnimationFrame(frame)

    let stream: MediaStream | null = null
    void (async () => {
      try {
        const constraints: MediaStreamConstraints = {
          video: cameraDeviceId ? { deviceId: { exact: cameraDeviceId } } : true,
          audio: false,
        }
        stream = await navigator.mediaDevices.getUserMedia(constraints)
        if (stopped || !videoRef.current) {
          stream.getTracks().forEach((t) => t.stop())
          return
        }
        videoRef.current.srcObject = stream
        await videoRef.current.play()
        flRef.current = await initFaceLandmarker()
      } catch (e) {
        console.warn('Camera/MediaPipe init failed:', e)
      }
    })()

    return () => {
      stopped = true
      if (rafRef.current !== null) cancelAnimationFrame(rafRef.current)
      stream?.getTracks().forEach((t) => t.stop())
      delete testApi.__nuintalker_pushGaze
    }
  }, [cameraDeviceId])

  return (
    <video
      ref={videoRef}
      playsInline
      muted
      className="pointer-events-none absolute -z-10 h-1 w-1 opacity-0"
      aria-hidden="true"
    />
  )
}
