import { useGazeStore } from '@/stores/gazeStore'

const SHOW_AFTER_MS = 2000

export function CameraStatusBanner() {
  const lostMs = useGazeStore((s) => s.faceLostMs)
  if (lostMs < SHOW_AFTER_MS) return null
  return (
    <div
      data-testid="camera-status-banner"
      role="status"
      className="pointer-events-none fixed top-4 right-4 z-40 max-w-xs rounded-xl bg-brand-700/90 px-4 py-3 text-sm text-fg shadow-lg"
    >
      Carer note: face not detected. Move into view of the camera.
    </div>
  )
}
