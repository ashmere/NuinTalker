import { forwardRef, useImperativeHandle, useRef } from 'react'
import type { CellRect, DwellState } from '@/types/gaze'
import { CLEAR_ITEM_ID, SPEAK_ALL_ITEM_ID } from '@/types/aac'

interface SentenceBarProps {
  words: string[]
  dwell: DwellState
  onSpeakAll: () => void
  onClear: () => void
}

export interface SentenceBarHandle {
  measure: () => CellRect[]
}

export const SentenceBar = forwardRef<SentenceBarHandle, SentenceBarProps>(function SentenceBar(
  { words, dwell, onSpeakAll, onClear },
  ref,
) {
  const speakRef = useRef<HTMLButtonElement | null>(null)
  const clearRef = useRef<HTMLButtonElement | null>(null)

  useImperativeHandle(
    ref,
    () => ({
      measure: () => {
        const rects: CellRect[] = []
        if (speakRef.current) {
          const r = speakRef.current.getBoundingClientRect()
          rects.push({
            id: SPEAK_ALL_ITEM_ID,
            left: r.left,
            top: r.top,
            right: r.right,
            bottom: r.bottom,
          })
        }
        if (clearRef.current) {
          const r = clearRef.current.getBoundingClientRect()
          rects.push({
            id: CLEAR_ITEM_ID,
            left: r.left,
            top: r.top,
            right: r.right,
            bottom: r.bottom,
          })
        }
        return rects
      },
    }),
    [],
  )

  function buttonClass(id: string) {
    const base =
      'flex items-center gap-2 rounded-2xl bg-brand-700 px-6 py-4 text-2xl font-medium border-4'
    return [base, dwell.activeId === id ? 'border-brand-200' : 'border-transparent'].join(' ')
  }

  return (
    <div className="flex h-24 w-full shrink-0 items-center gap-4 border-b border-brand-700/60 bg-brand-800 p-4">
      <div
        data-testid="sentence-words"
        className="flex h-full flex-1 items-center gap-2 overflow-x-auto overflow-y-hidden text-3xl whitespace-nowrap text-fg"
      >
        {words.length === 0 ? (
          <span className="text-muted text-xl italic">…</span>
        ) : (
          words.map((w, i) => (
            <span
              key={`${w}-${i}`}
              className="shrink-0 rounded-xl bg-brand-700/60 px-3 py-1 text-fg"
            >
              {w}
            </span>
          ))
        )}
      </div>
      <button
        ref={speakRef}
        type="button"
        data-cell-id={SPEAK_ALL_ITEM_ID}
        className={buttonClass(SPEAK_ALL_ITEM_ID)}
        onClick={onSpeakAll}
        aria-label="Speak the full sentence"
      >
        <span aria-hidden="true">🔊</span>
        <span>Speak</span>
      </button>
      <button
        ref={clearRef}
        type="button"
        data-cell-id={CLEAR_ITEM_ID}
        className={buttonClass(CLEAR_ITEM_ID)}
        onClick={onClear}
        aria-label="Clear the sentence"
      >
        <span aria-hidden="true">🧹</span>
        <span>Clear</span>
      </button>
    </div>
  )
})
