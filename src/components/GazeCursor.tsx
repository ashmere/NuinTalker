import { useGazeStore } from '@/stores/gazeStore'
import { useSettingsStore } from '@/stores/settingsStore'

export function GazeCursor() {
  const point = useGazeStore((s) => s.smoothed)
  const visible = useSettingsStore((s) => s.settings.showGazeCursor)
  if (!visible || !point) return null
  return (
    <div
      data-testid="gaze-cursor"
      className="pointer-events-none fixed z-50 h-4 w-4 -translate-x-1/2 -translate-y-1/2 rounded-full bg-brand-200/70 ring-2 ring-brand-50/40"
      style={{ left: point.x, top: point.y }}
      aria-hidden="true"
    />
  )
}
