import { afterEach, beforeEach, describe, expect, it } from 'vitest'
import { render, screen } from '@testing-library/react'
import { GazeCursor } from './GazeCursor'
import { useGazeStore } from '@/stores/gazeStore'
import { useSettingsStore } from '@/stores/settingsStore'
import { DEFAULT_SETTINGS } from '@/services/persistence'

beforeEach(() => {
  useGazeStore.setState({
    raw: null,
    smoothed: null,
    currentTargetId: null,
    faceLostMs: 0,
  })
  useSettingsStore.setState({
    settings: { ...DEFAULT_SETTINGS, showGazeCursor: true },
    hydrated: true,
  })
})

afterEach(() => {
  useSettingsStore.setState({
    settings: { ...DEFAULT_SETTINGS },
    hydrated: false,
  })
})

describe('GazeCursor', () => {
  it('does not render when no smoothed gaze', () => {
    render(<GazeCursor />)
    expect(screen.queryByTestId('gaze-cursor')).toBeNull()
  })

  it('renders when smoothed gaze and showGazeCursor are set', () => {
    useGazeStore.setState({ smoothed: { x: 100, y: 200 } })
    render(<GazeCursor />)
    const dot = screen.getByTestId('gaze-cursor')
    expect(dot.style.left).toBe('100px')
    expect(dot.style.top).toBe('200px')
  })

  it('hides when showGazeCursor is false', () => {
    useGazeStore.setState({ smoothed: { x: 100, y: 200 } })
    useSettingsStore.setState({
      settings: { ...DEFAULT_SETTINGS, showGazeCursor: false },
      hydrated: true,
    })
    render(<GazeCursor />)
    expect(screen.queryByTestId('gaze-cursor')).toBeNull()
  })
})
