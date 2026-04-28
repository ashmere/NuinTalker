import { forwardRef } from 'react'
import type { AacItem } from '@/types/aac'
import { useImportedBoardsStore } from '@/stores/importedBoardsStore'
import { asAppPath } from '@/utils/path'

interface AacCellProps {
  item: AacItem
  progress: number
  isActive: boolean
  onClick?: () => void
  cellId?: string
}

const RING_RADIUS = 110
const RING_CIRCUMFERENCE = 2 * Math.PI * RING_RADIUS

export const AacCell = forwardRef<HTMLButtonElement, AacCellProps>(function AacCell(
  { item, progress, isActive, onClick, cellId },
  ref,
) {
  const clamped = Math.max(0, Math.min(1, progress))
  const dashOffset = RING_CIRCUMFERENCE * (1 - clamped)
  const aria = `${item.text}${item.type === 'category' ? ', category' : ''}`
  const importedBlobUrl = useImportedBoardsStore((s) =>
    item.imageAssetId ? (s.assets.get(item.imageAssetId) ?? null) : null,
  )

  return (
    <button
      ref={ref}
      type="button"
      data-cell-id={cellId ?? item.id}
      onClick={onClick}
      aria-label={aria}
      className={[
        'relative flex h-full w-full min-h-0 min-w-0 flex-col items-center justify-center rounded-3xl bg-brand-700 shadow-lg select-none',
        'border-4',
        isActive ? 'border-brand-200' : 'border-transparent',
        'transition-colors duration-100 motion-reduce:transition-none',
      ].join(' ')}
    >
      <svg
        aria-hidden="true"
        className="pointer-events-none absolute inset-0 h-full w-full -rotate-90"
        viewBox="0 0 240 240"
      >
        <circle
          cx="120"
          cy="120"
          r={RING_RADIUS}
          fill="none"
          stroke="rgba(255,255,255,0.08)"
          strokeWidth="8"
        />
        <circle
          cx="120"
          cy="120"
          r={RING_RADIUS}
          fill="none"
          stroke="#9CBCC6"
          strokeWidth="10"
          strokeLinecap="round"
          strokeDasharray={RING_CIRCUMFERENCE}
          strokeDashoffset={dashOffset}
        />
      </svg>
      {importedBlobUrl ? (
        <img
          src={importedBlobUrl}
          alt=""
          aria-hidden="true"
          className="h-[clamp(80px,18vmin,180px)] w-auto rounded-xl bg-white p-1"
          draggable={false}
        />
      ) : item.symbol ? (
        <img
          src={asAppPath(`/symbols/${item.symbol}`)}
          alt=""
          aria-hidden="true"
          className="h-[clamp(80px,18vmin,180px)] w-auto rounded-xl bg-white p-1"
          draggable={false}
        />
      ) : (
        <span className="text-[clamp(48px,12vmin,120px)] leading-none" aria-hidden="true">
          {item.icon ?? '•'}
        </span>
      )}
      <span className="mt-2 text-[clamp(20px,3vmin,36px)] leading-tight font-medium text-fg">
        {item.text}
      </span>
    </button>
  )
})
