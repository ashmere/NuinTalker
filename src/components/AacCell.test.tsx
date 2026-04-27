import { describe, expect, it, vi } from 'vitest'
import { fireEvent, render, screen } from '@testing-library/react'
import { AacCell } from './AacCell'
import type { AacItem } from '@/types/aac'

const wordItem: AacItem = { id: 'more', text: 'More', type: 'word', icon: '➕' }
const catItem: AacItem = {
  id: 'food_cat',
  text: 'Food',
  type: 'category',
  icon: '🍎',
  children: [{ id: 'apple', text: 'Apple', type: 'word', icon: '🍎' }],
}

describe('AacCell', () => {
  it('renders the icon and label', () => {
    render(<AacCell item={wordItem} progress={0} isActive={false} />)
    expect(screen.getByText('More')).toBeInTheDocument()
    expect(screen.getByText('➕')).toBeInTheDocument()
  })

  it('fires onClick fallback when clicked', () => {
    const onClick = vi.fn()
    render(<AacCell item={wordItem} progress={0} isActive={false} onClick={onClick} />)
    fireEvent.click(screen.getByRole('button'))
    expect(onClick).toHaveBeenCalledTimes(1)
  })

  it('exposes a category-aware aria-label', () => {
    render(<AacCell item={catItem} progress={0} isActive={false} />)
    expect(screen.getByLabelText('Food, category')).toBeInTheDocument()
  })

  it('updates the dwell ring stroke offset with progress', () => {
    const { rerender, container } = render(
      <AacCell item={wordItem} progress={0} isActive={false} />,
    )
    const circles = container.querySelectorAll('circle')
    const ring = circles[circles.length - 1]!
    const offsetAt0 = ring.getAttribute('stroke-dashoffset')
    rerender(<AacCell item={wordItem} progress={1} isActive={false} />)
    const offsetAt1 = ring.getAttribute('stroke-dashoffset')
    expect(Number(offsetAt0)).toBeGreaterThan(Number(offsetAt1))
    expect(Number(offsetAt1)).toBeCloseTo(0, 1)
  })

  it('clamps progress outside [0, 1]', () => {
    const { container, rerender } = render(
      <AacCell item={wordItem} progress={-0.5} isActive={false} />,
    )
    const ring = container.querySelectorAll('circle')[1]!
    const offsetNegative = Number(ring.getAttribute('stroke-dashoffset'))
    rerender(<AacCell item={wordItem} progress={2} isActive={false} />)
    const offsetOver = Number(ring.getAttribute('stroke-dashoffset'))
    expect(offsetNegative).toBeGreaterThan(offsetOver)
  })

  it('marks active state via border class', () => {
    const { rerender } = render(<AacCell item={wordItem} progress={0} isActive={false} />)
    const btn = screen.getByRole('button')
    expect(btn.className).not.toContain('border-brand-200')
    rerender(<AacCell item={wordItem} progress={0} isActive={true} />)
    expect(btn.className).toContain('border-brand-200')
  })
})
