import type { ReactNode } from 'react'
import { useEffect, useRef } from 'react'

const HOLD_MS = 400
const SEQUENCE_WINDOW_MS = 3000
const TARGET_FRACTION = 0.12

type Corner = 'tl' | 'tr' | 'bl' | 'br'
const CORNER_ORDER: Corner[] = ['tl', 'tr', 'br', 'bl']

interface CarerLockProps {
  onUnlock: () => void
  children: ReactNode
}

function classifyCorner(x: number, y: number, w: number, h: number): Corner | null {
  const inLeft = x <= w * TARGET_FRACTION
  const inRight = x >= w * (1 - TARGET_FRACTION)
  const inTop = y <= h * TARGET_FRACTION
  const inBottom = y >= h * (1 - TARGET_FRACTION)
  if (inLeft && inTop) return 'tl'
  if (inRight && inTop) return 'tr'
  if (inLeft && inBottom) return 'bl'
  if (inRight && inBottom) return 'br'
  return null
}

export function CarerLock({ onUnlock, children }: CarerLockProps) {
  const sequenceRef = useRef<{ corner: Corner; t: number }[]>([])
  const holdRef = useRef<{ corner: Corner | null; startedAt: number }>({
    corner: null,
    startedAt: 0,
  })

  useEffect(() => {
    function onKeyDown(e: KeyboardEvent) {
      // Ctrl+S / Cmd+S opens the carer settings. We intentionally avoid the
      // OS-conventional "preferences" shortcuts (Ctrl+, / Cmd+,) because
      // macOS Accessibility Zoom intercepts both of those before the page
      // sees them. Cmd+S would normally trigger "Save Page As" in the
      // browser; preventDefault() blocks that.
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 's') {
        e.preventDefault()
        onUnlock()
      }
    }
    window.addEventListener('keydown', onKeyDown)
    return () => window.removeEventListener('keydown', onKeyDown)
  }, [onUnlock])

  function pointerDown(e: React.PointerEvent<HTMLDivElement>) {
    const corner = classifyCorner(e.clientX, e.clientY, window.innerWidth, window.innerHeight)
    holdRef.current = { corner, startedAt: performance.now() }
  }

  function pointerUp(e: React.PointerEvent<HTMLDivElement>) {
    const now = performance.now()
    const corner = classifyCorner(e.clientX, e.clientY, window.innerWidth, window.innerHeight)
    if (!corner || holdRef.current.corner !== corner) {
      holdRef.current = { corner: null, startedAt: 0 }
      return
    }
    if (now - holdRef.current.startedAt < HOLD_MS) {
      holdRef.current = { corner: null, startedAt: 0 }
      return
    }
    sequenceRef.current = sequenceRef.current.filter((s) => now - s.t <= SEQUENCE_WINDOW_MS)
    sequenceRef.current.push({ corner, t: now })
    const tail = sequenceRef.current.slice(-CORNER_ORDER.length).map((s) => s.corner)
    if (tail.length === CORNER_ORDER.length && tail.every((c, i) => c === CORNER_ORDER[i])) {
      sequenceRef.current = []
      onUnlock()
    }
    holdRef.current = { corner: null, startedAt: 0 }
  }

  return (
    <div
      data-testid="carer-lock"
      className="contents"
      onPointerDown={pointerDown}
      onPointerUp={pointerUp}
    >
      {children}
    </div>
  )
}
