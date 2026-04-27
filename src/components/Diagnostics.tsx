import { useEffect, useRef, useState } from 'react'
import { useGazeStore } from '@/stores/gazeStore'

interface Stats {
  fps: number
  rawXMin: number
  rawXMax: number
  rawYMin: number
  rawYMax: number
}

const HISTORY = 120

/**
 * Press Ctrl+D (or Cmd+D on macOS) to toggle. Top-right HUD that shows the
 * gaze pipeline's live numbers: face-seen, FPS, latest screen point, and the
 * recent range so you can tell whether the iris signal is producing motion.
 */
export function Diagnostics() {
  const [visible, setVisible] = useState(false)
  const [stats, setStats] = useState<Stats>({
    fps: 0,
    rawXMin: 1,
    rawXMax: 0,
    rawYMin: 1,
    rawYMax: 0,
  })
  const samples = useRef<{ x: number; y: number; t: number }[]>([])

  useEffect(() => {
    function onKey(e: KeyboardEvent) {
      if ((e.ctrlKey || e.metaKey) && (e.key === 'd' || e.key === 'D')) {
        e.preventDefault()
        setVisible((v) => !v)
      }
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [])

  useEffect(() => {
    if (!visible) return
    let raf = 0
    function tick() {
      const raw = useGazeStore.getState().raw
      if (raw) {
        const t = performance.now()
        samples.current.push({ x: raw.x, y: raw.y, t })
        if (samples.current.length > HISTORY) samples.current.shift()
        const recent = samples.current
        const xs = recent.map((s) => s.x)
        const ys = recent.map((s) => s.y)
        const oldest = recent[0]?.t ?? t
        const dt = (t - oldest) / 1000
        setStats({
          fps: dt > 0 ? recent.length / dt : 0,
          rawXMin: Math.min(...xs),
          rawXMax: Math.max(...xs),
          rawYMin: Math.min(...ys),
          rawYMax: Math.max(...ys),
        })
      }
      raf = requestAnimationFrame(tick)
    }
    raf = requestAnimationFrame(tick)
    return () => cancelAnimationFrame(raf)
  }, [visible])

  const smoothed = useGazeStore((s) => s.smoothed)
  const raw = useGazeStore((s) => s.raw)
  const target = useGazeStore((s) => s.currentTargetId)
  const faceLost = useGazeStore((s) => s.faceLostMs)

  if (!visible) return null

  return (
    <div
      data-testid="diagnostics"
      className="bg-brand-800/95 fixed top-4 left-4 z-50 max-w-sm rounded-xl border border-brand-700 p-3 font-mono text-xs leading-tight text-fg shadow-xl"
    >
      <div className="mb-1 font-semibold tracking-wide uppercase">Diagnostics — Ctrl+D to hide</div>
      <Row k="face seen" v={faceLost === 0 ? 'yes' : `lost ${Math.round(faceLost)}ms`} />
      <Row k="fps" v={stats.fps.toFixed(1)} />
      <Row
        k="raw screen x"
        v={raw ? raw.x.toFixed(0) : '—'}
        sub={`range ${stats.rawXMin.toFixed(0)} … ${stats.rawXMax.toFixed(0)}  span ${(
          stats.rawXMax - stats.rawXMin
        ).toFixed(0)}px`}
      />
      <Row
        k="raw screen y"
        v={raw ? raw.y.toFixed(0) : '—'}
        sub={`range ${stats.rawYMin.toFixed(0)} … ${stats.rawYMax.toFixed(0)}  span ${(
          stats.rawYMax - stats.rawYMin
        ).toFixed(0)}px`}
      />
      <Row k="smoothed" v={smoothed ? `${smoothed.x.toFixed(0)}, ${smoothed.y.toFixed(0)}` : '—'} />
      <Row k="dwell target" v={target ?? '—'} />
      <div className="text-muted mt-2 text-[10px]">
        Tip: large x-span + small y-span means vertical signal is missing. Look from a top corner to
        a bottom corner — y-span should grow above 200px.
      </div>
    </div>
  )
}

function Row({ k, v, sub }: { k: string; v: string; sub?: string }) {
  return (
    <div className="flex items-baseline justify-between gap-3">
      <span className="text-muted">{k}</span>
      <span className="text-right">
        <span className="font-semibold">{v}</span>
        {sub && <div className="text-muted text-[10px]">{sub}</div>}
      </span>
    </div>
  )
}
