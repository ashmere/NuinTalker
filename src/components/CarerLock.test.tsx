import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { fireEvent, render } from '@testing-library/react'
import { CarerLock } from './CarerLock'

beforeEach(() => {
  Object.defineProperty(window, 'innerWidth', { value: 1000, configurable: true })
  Object.defineProperty(window, 'innerHeight', { value: 800, configurable: true })
})

afterEach(() => {
  vi.restoreAllMocks()
})

describe('CarerLock', () => {
  it('opens on Ctrl+S keypress', () => {
    const onUnlock = vi.fn()
    render(
      <CarerLock onUnlock={onUnlock}>
        <div data-testid="child">child</div>
      </CarerLock>,
    )
    fireEvent.keyDown(window, { key: 's', ctrlKey: true })
    expect(onUnlock).toHaveBeenCalledTimes(1)
  })

  it('opens on Cmd+S keypress (macOS)', () => {
    const onUnlock = vi.fn()
    render(
      <CarerLock onUnlock={onUnlock}>
        <div data-testid="child">child</div>
      </CarerLock>,
    )
    fireEvent.keyDown(window, { key: 's', metaKey: true })
    expect(onUnlock).toHaveBeenCalledTimes(1)
  })

  it('also accepts uppercase S (caps lock or shift)', () => {
    const onUnlock = vi.fn()
    render(
      <CarerLock onUnlock={onUnlock}>
        <div>child</div>
      </CarerLock>,
    )
    fireEvent.keyDown(window, { key: 'S', metaKey: true })
    expect(onUnlock).toHaveBeenCalledTimes(1)
  })

  it('opens after the 4-corner long-press sequence (TL, TR, BR, BL)', async () => {
    const onUnlock = vi.fn()
    let now = 0
    vi.spyOn(performance, 'now').mockImplementation(() => now)
    const { getByTestId } = render(
      <CarerLock onUnlock={onUnlock}>
        <div data-testid="child" style={{ width: 1000, height: 800 }}>
          child
        </div>
      </CarerLock>,
    )
    const lock = getByTestId('carer-lock')

    function tap(corner: 'tl' | 'tr' | 'bl' | 'br') {
      const x = corner === 'tl' || corner === 'bl' ? 10 : 990
      const y = corner === 'tl' || corner === 'tr' ? 10 : 790
      fireEvent.pointerDown(lock, { clientX: x, clientY: y })
      now += 500
      fireEvent.pointerUp(lock, { clientX: x, clientY: y })
    }

    tap('tl')
    tap('tr')
    tap('br')
    tap('bl')
    expect(onUnlock).toHaveBeenCalledTimes(1)
  })

  it('does not open on a wrong-order sequence', () => {
    const onUnlock = vi.fn()
    let now = 0
    vi.spyOn(performance, 'now').mockImplementation(() => now)
    const { getByTestId } = render(
      <CarerLock onUnlock={onUnlock}>
        <div>child</div>
      </CarerLock>,
    )
    const lock = getByTestId('carer-lock')

    function tap(corner: 'tl' | 'tr' | 'bl' | 'br') {
      const x = corner === 'tl' || corner === 'bl' ? 10 : 990
      const y = corner === 'tl' || corner === 'tr' ? 10 : 790
      fireEvent.pointerDown(lock, { clientX: x, clientY: y })
      now += 500
      fireEvent.pointerUp(lock, { clientX: x, clientY: y })
    }

    tap('tl')
    tap('br')
    tap('tr')
    tap('bl')
    expect(onUnlock).not.toHaveBeenCalled()
  })

  it('does not open on a too-quick tap', () => {
    const onUnlock = vi.fn()
    let now = 0
    vi.spyOn(performance, 'now').mockImplementation(() => now)
    const { getByTestId } = render(
      <CarerLock onUnlock={onUnlock}>
        <div>child</div>
      </CarerLock>,
    )
    const lock = getByTestId('carer-lock')
    fireEvent.pointerDown(lock, { clientX: 10, clientY: 10 })
    now += 100 // < 400 ms hold
    fireEvent.pointerUp(lock, { clientX: 10, clientY: 10 })
    expect(onUnlock).not.toHaveBeenCalled()
  })
})
