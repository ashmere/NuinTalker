import type { CSSProperties } from 'react'
import { forwardRef, useImperativeHandle, useMemo, useRef, useState } from 'react'
import { AacCell } from './AacCell'
import type { AacItem } from '@/types/aac'
import { BACK_ITEM_ID } from '@/types/aac'
import type { CellRect, DwellState } from '@/types/gaze'

export type GridSize = '2x2' | '2x3' | '3x3' | '3x4' | 'flank-3x3'

interface AacGridProps {
  items: AacItem[]
  navStack: AacItem[]
  /**
   * Either a built-in `GridSize` literal, or an arbitrary `"<cols>x<rows>"`
   * string (e.g. `"6x6"` for an imported Project Core board). The latter form
   * is used when an imported AacConfig specifies its own native dimensions.
   */
  gridSize: GridSize | string
  dwell: DwellState
  onSelect: (item: AacItem) => void
  onBack: () => void
}

export interface AacGridHandle {
  measure: () => CellRect[]
}

const PAGE_NEXT_ITEM_ID = '__page_next__'
const PAGE_PREV_ITEM_ID = '__page_prev__'

const BACK_ITEM: AacItem = { id: BACK_ITEM_ID, text: 'Back', type: 'word', icon: '⬅️' }
// "Next" not "More" — the AAC vocabulary has its own "More" cell on the
// flank, and labelling the pagination cell the same word confuses users.
const NEXT_ITEM: AacItem = { id: PAGE_NEXT_ITEM_ID, text: 'Next', type: 'word', icon: '➡️' }
const PREV_ITEM: AacItem = { id: PAGE_PREV_ITEM_ID, text: 'Back', type: 'word', icon: '⬅️' }

interface SlotPlacement {
  item: AacItem
  /** 1-indexed CSS grid column. */
  col: number
  /** 1-indexed CSS grid row. */
  row: number
}

/**
 * "Flank-3x3" layout for the toddler default board:
 *
 *   .  w  w  w  .
 *   m  w  w  w  a
 *   .  w  w  w  .
 *
 * 5×3 grid; corners empty; left flank fixed to the "more" item, right flank
 * fixed to the "all done" item; centre 3×3 paginates the rest of the items.
 */
function flankPlacements(
  items: AacItem[],
  isNested: boolean,
  page: number,
  setPage: (updater: (p: number) => number) => void,
): { placements: SlotPlacement[]; totalPages: number } {
  const placements: SlotPlacement[] = []

  const leftFlank = items.find((i) => i.id === 'more') ?? null
  const rightFlank = items.find((i) => i.id === 'done') ?? null
  const flankIds = new Set([leftFlank?.id, rightFlank?.id].filter(Boolean) as string[])
  const centreItems = items.filter((i) => !flankIds.has(i.id))

  // Centre is a 3x3 = 9 cells. When nested, one cell is the Back cell.
  // When paged, prev/next cells take cells too.
  const centreCapacity = 9
  const reservedForBack = isNested ? 1 : 0

  // Compute how many pages we need
  let totalPages = 1
  if (centreItems.length > centreCapacity - reservedForBack) {
    const internalPerPage = centreCapacity - reservedForBack - 2 // prev+next
    const edgePerPage = centreCapacity - reservedForBack - 1 // prev OR next
    if (centreItems.length <= 2 * edgePerPage) {
      totalPages = 2
    } else {
      totalPages = 2 + Math.ceil((centreItems.length - 2 * edgePerPage) / internalPerPage)
    }
  }

  const safePage = Math.min(page, totalPages - 1)

  // Place flanks
  if (leftFlank) placements.push({ item: leftFlank, col: 1, row: 2 })
  if (rightFlank) placements.push({ item: rightFlank, col: 5, row: 2 })

  // Build the centre slot list (with nav cells).
  const isFirst = safePage === 0
  const isLast = safePage === totalPages - 1
  const navCount = reservedForBack + (isFirst ? 0 : 1) + (isLast ? 0 : 1)
  const itemsThisPage = centreCapacity - navCount

  // Determine starting index across pages.
  let start = 0
  for (let p = 0; p < safePage; p += 1) {
    const pIsFirst = p === 0
    const pIsLast = p === totalPages - 1
    const pNav = reservedForBack + (pIsFirst ? 0 : 1) + (pIsLast ? 0 : 1)
    start += centreCapacity - pNav
  }
  const slice = centreItems.slice(start, start + itemsThisPage)

  const centreSlots: AacItem[] = []
  if (isNested) centreSlots.push(BACK_ITEM)
  if (!isFirst) centreSlots.push(PREV_ITEM)
  centreSlots.push(...slice)
  if (!isLast) centreSlots.push(NEXT_ITEM)

  // Place the centre slots in a 3-row, 3-col block: cols 2..4, rows 1..3.
  centreSlots.forEach((item, i) => {
    const col = 2 + (i % 3)
    const row = 1 + Math.floor(i / 3)
    placements.push({ item, col, row })
  })

  void setPage // setPage is used by handleClick higher up; included in signature for future direct paging.
  return { placements, totalPages }
}

function parseRectGridSize(size: string): { cols: number; rows: number } {
  if (size === 'flank-3x3') return { cols: 5, rows: 3 }
  const [c, r] = size.split('x').map((n) => Math.max(1, Number(n) || 0))
  return { cols: c ?? 2, rows: r ?? 3 }
}

function gridStyle(cols: number, rows: number): CSSProperties {
  // Constrain grid to a roughly-square cell aspect ratio.
  const maxWidth = `min(95vw, calc(95vh * ${cols} / ${rows}))`
  return {
    gridTemplateColumns: `repeat(${cols}, minmax(0, 1fr))`,
    gridTemplateRows: `repeat(${rows}, minmax(0, 1fr))`,
    maxWidth,
  }
}

export const AacGrid = forwardRef<AacGridHandle, AacGridProps>(function AacGrid(
  { items, navStack, gridSize, dwell, onSelect, onBack },
  ref,
) {
  const cellRefs = useRef<Map<string, HTMLButtonElement>>(new Map())
  const [page, setPage] = useState(0)
  const isNested = navStack.length > 0
  const { cols, rows } = parseRectGridSize(gridSize)

  // Reset to page 0 when items change.
  const lastItemsRef = useRef(items)
  if (lastItemsRef.current !== items) {
    lastItemsRef.current = items
    if (page !== 0) setPage(0)
  }

  const { placements, totalPages } = useMemo(() => {
    if (gridSize === 'flank-3x3') {
      return flankPlacements(items, isNested, page, setPage)
    }
    return rectPlacements(items, isNested, page, cols, rows)
  }, [gridSize, items, isNested, page, cols, rows])

  useImperativeHandle(
    ref,
    () => ({
      measure: () => {
        const rects: CellRect[] = []
        cellRefs.current.forEach((el, id) => {
          const r = el.getBoundingClientRect()
          rects.push({ id, left: r.left, top: r.top, right: r.right, bottom: r.bottom })
        })
        return rects
      },
    }),
    [],
  )

  function setCellRef(id: string) {
    return (el: HTMLButtonElement | null) => {
      if (el) cellRefs.current.set(id, el)
      else cellRefs.current.delete(id)
    }
  }

  function handleClick(item: AacItem) {
    if (item.id === BACK_ITEM_ID) onBack()
    else if (item.id === PAGE_NEXT_ITEM_ID) setPage((p) => Math.min(p + 1, totalPages - 1))
    else if (item.id === PAGE_PREV_ITEM_ID) setPage((p) => Math.max(p - 1, 0))
    else onSelect(item)
  }

  // Larger grids need smaller gaps; otherwise the gap eats the cells. The
  // 6vw default is right for a 2x3 / flank-3x3 (Mat's design choice). For
  // imported 6x6 boards we shrink to 1.5vw so the cells stay readable.
  const gapSize = Math.max(cols, rows) >= 5 ? '1.5vw' : '6vw'

  return (
    <div className="flex h-full w-full items-center justify-center p-3">
      <div
        className="grid h-full w-full"
        style={{ ...gridStyle(cols, rows), columnGap: gapSize, rowGap: gapSize }}
      >
        {placements.map(({ item, col, row }) => (
          <div
            key={item.id}
            style={{ gridColumn: col, gridRow: row }}
            className="flex h-full w-full"
          >
            <AacCell
              ref={setCellRef(item.id)}
              item={item}
              progress={dwell.activeId === item.id ? dwell.progress : 0}
              isActive={dwell.activeId === item.id}
              onClick={() => handleClick(item)}
            />
          </div>
        ))}
      </div>
    </div>
  )
})

/** Standard rectangular layout (2x2, 2x3, 3x3, 3x4) with paging. */
function rectPlacements(
  items: AacItem[],
  isNested: boolean,
  page: number,
  cols: number,
  rows: number,
): { placements: SlotPlacement[]; totalPages: number } {
  const capacity = cols * rows
  const reserved = isNested ? 1 : 0
  let totalPages = 1
  if (items.length > capacity - reserved) {
    const internalPerPage = capacity - reserved - 2
    const edgePerPage = capacity - reserved - 1
    if (items.length <= 2 * edgePerPage) totalPages = 2
    else totalPages = 2 + Math.ceil((items.length - 2 * edgePerPage) / internalPerPage)
  }

  const safePage = Math.min(page, totalPages - 1)
  const isFirst = safePage === 0
  const isLast = safePage === totalPages - 1
  const navCount = reserved + (isFirst ? 0 : 1) + (isLast ? 0 : 1)
  const itemsThisPage = capacity - navCount
  let start = 0
  for (let p = 0; p < safePage; p += 1) {
    const pIsFirst = p === 0
    const pIsLast = p === totalPages - 1
    const pNav = reserved + (pIsFirst ? 0 : 1) + (pIsLast ? 0 : 1)
    start += capacity - pNav
  }
  const slice = items.slice(start, start + itemsThisPage)
  const slots: AacItem[] = []
  if (isNested) slots.push(BACK_ITEM)
  if (!isFirst) slots.push(PREV_ITEM)
  slots.push(...slice)
  if (!isLast) slots.push(NEXT_ITEM)

  const placements: SlotPlacement[] = slots.map((item, i) => ({
    item,
    col: 1 + (i % cols),
    row: 1 + Math.floor(i / cols),
  }))
  return { placements, totalPages }
}
