import { useEffect, useRef, useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { useGazeStore } from '@/stores/gazeStore'
import { fitAffine, identityCalibration } from '@/services/calibration'
import { setCalibration } from '@/services/persistence'
import type { CalibrationSample, CalibrationData } from '@/types/calibration'

const TARGETS: ReadonlyArray<{ x: number; y: number }> = [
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

const SAMPLES_PER_POINT = 30
const SAMPLE_INTERVAL_MS = 50

export function CalibrationScreen() {
  const navigate = useNavigate()
  const [pointIndex, setPointIndex] = useState(0)
  const [samplesCollected, setSamplesCollected] = useState(0)
  const samplesRef = useRef<CalibrationSample[]>([])

  useEffect(() => {
    const id = window.setInterval(() => {
      const point = useGazeStore.getState().smoothed
      if (!point) return
      const target = TARGETS[pointIndex]
      if (!target) return
      const observed = {
        x: point.x / window.innerWidth,
        y: point.y / window.innerHeight,
      }
      samplesRef.current.push({ observed, target })
      const collectedThisPoint = samplesRef.current.filter(
        (s) => s.target.x === target.x && s.target.y === target.y,
      ).length
      setSamplesCollected(collectedThisPoint)
      if (collectedThisPoint >= SAMPLES_PER_POINT) {
        if (pointIndex + 1 < TARGETS.length) {
          setPointIndex(pointIndex + 1)
          setSamplesCollected(0)
        } else {
          let cal: CalibrationData
          try {
            cal = fitAffine(samplesRef.current)
          } catch {
            cal = identityCalibration()
          }
          void setCalibration(cal).then(() => navigate('/'))
        }
      }
    }, SAMPLE_INTERVAL_MS)
    return () => window.clearInterval(id)
  }, [pointIndex, navigate])

  function skip() {
    void setCalibration(identityCalibration()).then(() => navigate('/'))
  }

  const target = TARGETS[pointIndex]!
  const progress = samplesCollected / SAMPLES_PER_POINT

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-bg">
      <div
        data-testid="calibration-target"
        className="absolute h-12 w-12 -translate-x-1/2 -translate-y-1/2 rounded-full bg-brand-200 ring-4 ring-brand-50/40"
        style={{
          left: `${target.x * 100}%`,
          top: `${target.y * 100}%`,
          opacity: 0.6 + 0.4 * progress,
        }}
      />
      <div className="absolute top-6 left-6 text-fg/80 text-sm">
        Point {pointIndex + 1} of {TARGETS.length}
      </div>
      <button
        type="button"
        onClick={skip}
        className="absolute right-6 bottom-6 rounded-xl bg-brand-700 px-4 py-2 text-fg"
      >
        Skip for now
      </button>
    </div>
  )
}
