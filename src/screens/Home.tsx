import { useEffect, useMemo, useRef, useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { AacGrid, type AacGridHandle } from '@/components/AacGrid'
import { SentenceBar, type SentenceBarHandle } from '@/components/SentenceBar'
import { GazeCursor } from '@/components/GazeCursor'
import { CameraStatusBanner } from '@/components/CameraStatusBanner'
import { CarerLock } from '@/components/CarerLock'
import { useGazeStore } from '@/stores/gazeStore'
import { useSentenceStore } from '@/stores/sentenceStore'
import { useSettingsStore } from '@/stores/settingsStore'
import { loadConfigFromUrl } from '@/services/configLoader'
import { asAppPath } from '@/utils/path'
import { speak } from '@/services/tts'
import { createDwellSelector } from '@/services/dwellSelector'
import type { AacConfig, AacItem } from '@/types/aac'
import { CLEAR_ITEM_ID, SPEAK_ALL_ITEM_ID, isCategory, isSpeakable } from '@/types/aac'
import type { CellRect } from '@/types/gaze'

export function HomeScreen() {
  const navigate = useNavigate()
  const settings = useSettingsStore((s) => s.settings)
  const sentenceWords = useSentenceStore((s) => s.words)
  const sentenceAppend = useSentenceStore((s) => s.append)
  const sentenceClear = useSentenceStore((s) => s.clear)
  const sentenceSpeakAll = useSentenceStore((s) => s.speakAll)

  const [config, setConfig] = useState<AacConfig | null>(null)
  const [navStack, setNavStack] = useState<AacItem[]>([])
  const [dwell, setDwell] = useState({ activeId: null as string | null, progress: 0, fired: false })
  const [error, setError] = useState<string | null>(null)

  const gridRef = useRef<AacGridHandle | null>(null)
  const sentenceRef = useRef<SentenceBarHandle | null>(null)
  const handleSelectRef = useRef<(item: AacItem) => void>(() => {})
  const handleBackRef = useRef<() => void>(() => {})

  const visibleItems = useMemo(() => {
    if (!config) return []
    if (navStack.length === 0) return config.items
    const top = navStack[navStack.length - 1]!
    return top.children ?? []
  }, [config, navStack])

  // Imported boards (those with a boardId set by the OBF importer) preserve
  // the board author's native rows × columns layout. Built-in YAMLs honour
  // the user's gridSize setting (which can be 'flank-3x3' or a rectangular
  // size). Without this distinction, Project Core's 6×6 layout would be
  // forced through the user's flank-3x3 default — destroying the structure
  // the original carer encoded into the board.
  const configBoardId = config?.boardId
  const configRows = config?.rows
  const configCols = config?.columns
  const effectiveGridSize = useMemo(() => {
    if (configBoardId && configRows && configCols) {
      return `${configCols}x${configRows}`
    }
    return settings.gridSize
  }, [configBoardId, configRows, configCols, settings.gridSize])

  const visibleItemsRef = useRef<AacItem[]>([])
  useEffect(() => {
    visibleItemsRef.current = visibleItems
  }, [visibleItems])

  useEffect(() => {
    let cancelled = false
    loadConfigFromUrl(asAppPath(settings.vocabFile))
      .then((cfg) => {
        if (cancelled) return
        setConfig(cfg)
        setNavStack([])
      })
      .catch((e) =>
        setError(`Failed to load vocabulary: ${e instanceof Error ? e.message : 'error'}`),
      )
    return () => {
      cancelled = true
    }
  }, [settings.vocabFile])

  function handleSelect(item: AacItem) {
    if (isCategory(item)) {
      setNavStack((s) => [...s, item])
      return
    }
    if (item.id === SPEAK_ALL_ITEM_ID) {
      sentenceSpeakAll(settings.voiceId)
      return
    }
    if (item.id === CLEAR_ITEM_ID) {
      sentenceClear()
      return
    }
    if (isSpeakable(item)) {
      speak(item.text, settings.voiceId ?? undefined)
      sentenceAppend(item.text)
    }
  }

  function handleBack() {
    setNavStack((s) => s.slice(0, -1))
  }

  useEffect(() => {
    handleSelectRef.current = handleSelect
    handleBackRef.current = handleBack
  })

  function unlock() {
    navigate('/settings')
  }

  // Per-frame loop: read gaze from the global store, drive the dwell selector,
  // emit a selection. The camera + MediaPipe lifecycle lives in <GazePipeline>.
  useEffect(() => {
    if (!config) return
    let stopped = false
    const dwellSelector = createDwellSelector({
      dwellMs: settings.dwellMs,
      cooldownMs: settings.cooldownMs,
      exitGraceMs: settings.exitGraceMs,
      jitterTolerancePx: settings.jitterTolerancePx,
    })
    let raf = 0

    function frame(ts: number) {
      if (stopped) return
      const gaze = useGazeStore.getState().smoothed
      if (gaze) {
        const cellRects: CellRect[] = [
          ...(gridRef.current?.measure() ?? []),
          ...(sentenceRef.current?.measure() ?? []),
        ]
        const out = dwellSelector.update(ts, gaze, cellRects)
        setDwell(out)
        useGazeStore.getState().setTarget(out.activeId)
        if (out.fired && out.activeId) {
          if (out.activeId === '__back__') {
            handleBackRef.current()
          } else if (out.activeId === SPEAK_ALL_ITEM_ID) {
            handleSelectRef.current({ id: SPEAK_ALL_ITEM_ID, text: 'Speak', type: 'word' })
          } else if (out.activeId === CLEAR_ITEM_ID) {
            handleSelectRef.current({ id: CLEAR_ITEM_ID, text: 'Clear', type: 'word' })
          } else {
            const matched = visibleItemsRef.current.find((i) => i.id === out.activeId)
            if (matched) handleSelectRef.current(matched)
          }
        }
      }
      raf = requestAnimationFrame(frame)
    }
    raf = requestAnimationFrame(frame)

    return () => {
      stopped = true
      cancelAnimationFrame(raf)
    }
  }, [
    config,
    settings.dwellMs,
    settings.cooldownMs,
    settings.exitGraceMs,
    settings.jitterTolerancePx,
  ])

  if (error) {
    return (
      <div className="flex h-full items-center justify-center p-8 text-center">
        <p>{error}</p>
      </div>
    )
  }

  if (!config) {
    return (
      <div className="flex h-full items-center justify-center p-8 text-center">
        <p>Loading vocabulary…</p>
      </div>
    )
  }

  return (
    <CarerLock onUnlock={unlock}>
      <div className="flex h-full flex-col">
        <SentenceBar
          ref={sentenceRef}
          words={sentenceWords}
          dwell={dwell}
          onSpeakAll={() => sentenceSpeakAll(settings.voiceId)}
          onClear={sentenceClear}
        />
        <div className="flex flex-1 items-stretch">
          <AacGrid
            ref={gridRef}
            items={visibleItems}
            navStack={navStack}
            gridSize={effectiveGridSize}
            dwell={dwell}
            onSelect={handleSelect}
            onBack={handleBack}
          />
        </div>
        <GazeCursor />
        <CameraStatusBanner />
      </div>
    </CarerLock>
  )
}
