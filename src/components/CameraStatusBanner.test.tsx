import { beforeEach, describe, expect, it } from 'vitest'
import { render, screen } from '@testing-library/react'
import { CameraStatusBanner } from './CameraStatusBanner'
import { useGazeStore } from '@/stores/gazeStore'

beforeEach(() => {
  useGazeStore.setState({ raw: null, smoothed: null, currentTargetId: null, faceLostMs: 0 })
})

describe('CameraStatusBanner', () => {
  it('hides under 2000 ms face-lost', () => {
    useGazeStore.setState({ faceLostMs: 1500 })
    render(<CameraStatusBanner />)
    expect(screen.queryByTestId('camera-status-banner')).toBeNull()
  })

  it('shows at or beyond 2000 ms face-lost', () => {
    useGazeStore.setState({ faceLostMs: 2500 })
    render(<CameraStatusBanner />)
    expect(screen.getByTestId('camera-status-banner')).toBeInTheDocument()
  })
})
