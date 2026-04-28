import { useEffect, useRef, useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { useSettingsStore } from '@/stores/settingsStore'
import { useImportedBoardsStore } from '@/stores/importedBoardsStore'
import { listVoices, onVoicesChanged } from '@/services/tts'
import { parseObfWithInlineAssets, parseObz } from '@/services/obzImporter'
import type { SettingsState } from '@/services/persistence'
import type { AacConfig } from '@/types/aac'

const BUILTIN_VOCAB_FILES = [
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
  const importedBoards = useImportedBoardsStore((s) => s.boards)
  const importedHydrated = useImportedBoardsStore((s) => s.hydrated)
  const addBoard = useImportedBoardsStore((s) => s.add)
  const removeBoard = useImportedBoardsStore((s) => s.remove)
  const hydrateBoards = useImportedBoardsStore((s) => s.hydrate)

  const [voices, setVoices] = useState<SpeechSynthesisVoice[]>(() => listVoices())
  const [cameras, setCameras] = useState<MediaDeviceInfo[]>([])
  const [importStatus, setImportStatus] = useState<
    | { kind: 'idle' }
    | { kind: 'busy' }
    | { kind: 'success'; name: string }
    | { kind: 'error'; message: string }
  >({ kind: 'idle' })
  const fileInputRef = useRef<HTMLInputElement | null>(null)

  useEffect(() => onVoicesChanged(() => setVoices(listVoices())), [])

  useEffect(() => {
    if (!importedHydrated) void hydrateBoards()
  }, [importedHydrated, hydrateBoards])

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

  async function handleImport(e: React.ChangeEvent<HTMLInputElement>) {
    const file = e.target.files?.[0]
    if (!file) return
    setImportStatus({ kind: 'busy' })
    try {
      const lower = file.name.toLowerCase()
      let bundle:
        | { root: AacConfig; assets: Map<string, Blob> }
        | { root: AacConfig; assets: Map<string, Blob> }
      if (lower.endsWith('.obz')) {
        const buffer = await file.arrayBuffer()
        bundle = parseObz(new Uint8Array(buffer))
      } else if (lower.endsWith('.obf') || file.type === 'application/json' || file.type === '') {
        const text = await file.text()
        bundle = parseObfWithInlineAssets(text)
      } else {
        throw new Error(`Unrecognised file type: ${file.name}`)
      }
      const id = bundle.root.boardId ?? `import-${Date.now()}`
      await addBoard(id, bundle.root, bundle.assets)
      setImportStatus({ kind: 'success', name: bundle.root.name ?? id })
      // Switch the active vocab to the newly imported board so the carer sees it on Home.
      await update({ vocabFile: `imported://${id}` })
    } catch (err) {
      setImportStatus({
        kind: 'error',
        message: err instanceof Error ? err.message : 'Import failed',
      })
    } finally {
      if (fileInputRef.current) fileInputRef.current.value = ''
    }
  }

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
          <optgroup label="Built-in">
            {BUILTIN_VOCAB_FILES.map((f) => (
              <option key={f} value={f}>
                {f.replace('/configs/', '').replace('.yaml', '')}
              </option>
            ))}
          </optgroup>
          {importedBoards.length > 0 && (
            <optgroup label="Imported">
              {importedBoards.map((b) => (
                <option key={b.id} value={`imported://${b.id}`}>
                  {b.name}
                </option>
              ))}
            </optgroup>
          )}
        </select>
      </fieldset>

      <fieldset className="space-y-2">
        <label className="block text-lg">Imported boards (.obf / .obz)</label>
        <p className="text-muted text-sm">
          Import a board file from PrAACtical AAC, OpenAAC, CoughDrop public sets, or any tool that
          exports the Open Board Format. Files stay on this device.
        </p>
        <div className="flex items-center gap-3">
          <input
            ref={fileInputRef}
            type="file"
            accept=".obf,.obz,application/json,application/zip"
            onChange={(e) => void handleImport(e)}
            className="block w-full rounded-xl border border-brand-700 bg-brand-800 p-2 text-sm text-fg file:mr-3 file:rounded-md file:border-0 file:bg-brand-600 file:px-3 file:py-1 file:text-fg"
          />
        </div>
        {importStatus.kind === 'busy' && <p className="text-muted">Importing…</p>}
        {importStatus.kind === 'success' && (
          <p className="text-emerald-300">
            Imported &ldquo;{importStatus.name}&rdquo; and made it active.
          </p>
        )}
        {importStatus.kind === 'error' && (
          <p className="text-red-300">Import failed: {importStatus.message}</p>
        )}

        {importedBoards.length > 0 && (
          <ul className="mt-2 space-y-1">
            {importedBoards.map((b) => (
              <li
                key={b.id}
                className="flex items-center justify-between rounded-lg bg-brand-700/50 px-3 py-2"
              >
                <span>{b.name}</span>
                <button
                  type="button"
                  onClick={() => void removeBoard(b.id)}
                  className="rounded-md bg-brand-600 px-2 py-1 text-sm"
                >
                  Delete
                </button>
              </li>
            ))}
          </ul>
        )}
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
