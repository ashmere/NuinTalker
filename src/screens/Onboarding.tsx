import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { useProfileStore } from '@/stores/profileStore'
import { useSettingsStore } from '@/stores/settingsStore'

const VOCAB_OPTIONS = [
  { value: '/configs/toddler.yaml', label: 'Toddler core vocabulary (recommended)' },
  { value: '/configs/default.yaml', label: 'Minimal default' },
  { value: '/configs/categories.yaml', label: 'Categories example' },
]

export function OnboardingScreen() {
  const navigate = useNavigate()
  const setActive = useProfileStore((s) => s.setActive)
  const update = useSettingsStore((s) => s.update)
  const [step, setStep] = useState<'welcome' | 'camera' | 'vocab' | 'calibrate'>('welcome')
  const [vocab, setVocab] = useState(VOCAB_OPTIONS[0]!.value)
  const [error, setError] = useState<string | null>(null)

  async function requestCamera() {
    setError(null)
    try {
      const stream = await navigator.mediaDevices.getUserMedia({ video: true, audio: false })
      stream.getTracks().forEach((t) => t.stop())
      setStep('vocab')
    } catch (e) {
      setError(`Camera permission required: ${e instanceof Error ? e.message : 'unknown error'}`)
    }
  }

  async function finalise(calibrate: boolean) {
    await update({ vocabFile: vocab })
    await setActive('default')
    navigate(calibrate ? '/calibration' : '/')
  }

  return (
    <div className="mx-auto flex min-h-full max-w-xl flex-col justify-center gap-8 p-8 text-center">
      <img src="/logo.png" alt="" className="mx-auto h-24 w-24 rounded-2xl shadow" />
      <h1 className="text-4xl font-semibold">NuinTalker</h1>

      {step === 'welcome' && (
        <>
          <p className="text-xl">
            Welcome. NuinTalker lets a child speak by looking at words on the screen.
          </p>
          <button
            type="button"
            onClick={() => setStep('camera')}
            className="mx-auto rounded-xl bg-brand-600 px-6 py-3 text-xl"
          >
            Get started
          </button>
        </>
      )}

      {step === 'camera' && (
        <>
          <p className="text-xl">We need camera access to track your child&apos;s gaze.</p>
          <p className="text-muted text-base">
            All processing happens on this device. No video leaves the laptop.
          </p>
          {error && <p className="text-red-300">{error}</p>}
          <button
            type="button"
            onClick={() => void requestCamera()}
            className="mx-auto rounded-xl bg-brand-600 px-6 py-3 text-xl"
          >
            Allow camera
          </button>
        </>
      )}

      {step === 'vocab' && (
        <>
          <p className="text-xl">Choose a vocabulary to start with.</p>
          <select
            value={vocab}
            onChange={(e) => setVocab(e.target.value)}
            className="mx-auto rounded-xl bg-brand-700 p-3 text-lg"
          >
            {VOCAB_OPTIONS.map((o) => (
              <option key={o.value} value={o.value}>
                {o.label}
              </option>
            ))}
          </select>
          <button
            type="button"
            onClick={() => setStep('calibrate')}
            className="mx-auto rounded-xl bg-brand-600 px-6 py-3 text-xl"
          >
            Next
          </button>
        </>
      )}

      {step === 'calibrate' && (
        <>
          <p className="text-xl">Calibration improves accuracy. Takes about 30 seconds.</p>
          <div className="flex justify-center gap-3">
            <button
              type="button"
              onClick={() => void finalise(true)}
              className="rounded-xl bg-brand-600 px-6 py-3 text-xl"
            >
              Calibrate now
            </button>
            <button
              type="button"
              onClick={() => void finalise(false)}
              className="rounded-xl bg-brand-700 px-6 py-3 text-xl"
            >
              Skip — hand to child
            </button>
          </div>
        </>
      )}
    </div>
  )
}
