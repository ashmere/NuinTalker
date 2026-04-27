import { useEffect, useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { useSettingsStore } from '@/stores/settingsStore'
import { listVoices, onVoicesChanged } from '@/services/tts'
import type { SettingsState } from '@/services/persistence'

const VOCAB_FILES = [
  '/configs/toddler.yaml',
  '/configs/default.yaml',
  '/configs/categories.yaml',
] as const

const GRID_OPTIONS: ReadonlyArray<SettingsState['gridSize']> = [
  'flank-3x3',
  '2x2',
  '2x3',
  '3x3',
  '3x4',
]

const GRID_LABELS: Record<SettingsState['gridSize'], string> = {
  'flank-3x3': '3×3 with More / All Done flanks (recommended)',
  '2x2': '2 × 2 (4 cells)',
  '2x3': '2 × 3 (6 cells)',
  '3x3': '3 × 3 (9 cells)',
  '3x4': '3 × 4 (12 cells)',
}

export function SettingsScreen() {
  const navigate = useNavigate()
  const settings = useSettingsStore((s) => s.settings)
  const update = useSettingsStore((s) => s.update)
  const reset = useSettingsStore((s) => s.resetToDefaults)

  const [voices, setVoices] = useState<SpeechSynthesisVoice[]>(() => listVoices())
  const [cameras, setCameras] = useState<MediaDeviceInfo[]>([])

  useEffect(() => onVoicesChanged(() => setVoices(listVoices())), [])

  useEffect(() => {
    if (!navigator.mediaDevices?.enumerateDevices) return
    let cancelled = false
    navigator.mediaDevices.enumerateDevices().then((devices) => {
      if (cancelled) return
      setCameras(devices.filter((d) => d.kind === 'videoinput'))
    })
    return () => {
      cancelled = true
    }
  }, [])

  return (
    <div className="mx-auto max-w-2xl space-y-6 p-8">
      <header className="flex items-center justify-between">
        <h1 className="text-3xl font-semibold">Carer settings</h1>
        <button
          type="button"
          onClick={() => navigate('/')}
          className="rounded-xl bg-brand-700 px-4 py-2"
        >
          Done
        </button>
      </header>

      <fieldset className="space-y-2">
        <label className="block text-lg">
          Dwell time: <span className="font-mono">{settings.dwellMs} ms</span>
        </label>
        <input
          type="range"
          min={400}
          max={1500}
          step={50}
          value={settings.dwellMs}
          onChange={(e) => void update({ dwellMs: Number(e.target.value) })}
          className="w-full"
        />
      </fieldset>

      <fieldset className="space-y-2">
        <label className="block text-lg">Grid size</label>
        <select
          value={settings.gridSize}
          onChange={(e) => void update({ gridSize: e.target.value as SettingsState['gridSize'] })}
          className="w-full rounded-xl bg-brand-700 p-2 text-fg"
        >
          {GRID_OPTIONS.map((g) => (
            <option key={g} value={g}>
              {GRID_LABELS[g]}
            </option>
          ))}
        </select>
      </fieldset>

      <fieldset className="space-y-2">
        <label className="block text-lg">Vocabulary</label>
        <select
          value={settings.vocabFile}
          onChange={(e) => void update({ vocabFile: e.target.value })}
          className="w-full rounded-xl bg-brand-700 p-2 text-fg"
        >
          {VOCAB_FILES.map((f) => (
            <option key={f} value={f}>
              {f.replace('/configs/', '').replace('.yaml', '')}
            </option>
          ))}
        </select>
      </fieldset>

      <fieldset className="space-y-2">
        <label className="block text-lg">Voice</label>
        <select
          value={settings.voiceId ?? ''}
          onChange={(e) => void update({ voiceId: e.target.value || null })}
          className="w-full rounded-xl bg-brand-700 p-2 text-fg"
        >
          <option value="">(default)</option>
          {voices.map((v) => (
            <option key={v.voiceURI} value={v.name}>
              {v.name} — {v.lang}
            </option>
          ))}
        </select>
      </fieldset>

      <fieldset className="space-y-2">
        <label className="block text-lg">Camera</label>
        <select
          value={settings.cameraDeviceId ?? ''}
          onChange={(e) => void update({ cameraDeviceId: e.target.value || null })}
          className="w-full rounded-xl bg-brand-700 p-2 text-fg"
        >
          <option value="">(default)</option>
          {cameras.map((c) => (
            <option key={c.deviceId} value={c.deviceId}>
              {c.label || `Camera ${c.deviceId.slice(0, 6)}`}
            </option>
          ))}
        </select>
      </fieldset>

      <fieldset className="flex items-center gap-3">
        <input
          id="show-gaze-cursor"
          type="checkbox"
          checked={settings.showGazeCursor}
          onChange={(e) => void update({ showGazeCursor: e.target.checked })}
        />
        <label htmlFor="show-gaze-cursor" className="text-lg">
          Show gaze cursor (recommended — helps the user see where they&rsquo;re looking)
        </label>
      </fieldset>

      <div className="flex gap-3">
        <button
          type="button"
          onClick={() => navigate('/calibration')}
          className="rounded-xl bg-brand-600 px-4 py-2"
        >
          Re-calibrate
        </button>
        <button
          type="button"
          onClick={() => void reset()}
          className="rounded-xl bg-brand-700 px-4 py-2"
        >
          Reset to defaults
        </button>
      </div>
    </div>
  )
}
