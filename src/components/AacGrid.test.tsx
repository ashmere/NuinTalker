import { describe, expect, it, vi } from 'vitest'
import { fireEvent, render, screen } from '@testing-library/react'
import { AacGrid } from './AacGrid'
import type { AacItem } from '@/types/aac'

const more: AacItem = { id: 'more', text: 'More', type: 'word', icon: '➕' }
const food: AacItem = {
  id: 'food_cat',
  text: 'Food',
  type: 'category',
  icon: '🍎',
  children: [{ id: 'apple', text: 'Apple', type: 'word', icon: '🍎' }],
}

const idleDwell = { activeId: null, progress: 0, fired: false }

describe('AacGrid', () => {
  it('renders all items at root', () => {
    render(
      <AacGrid
        items={[more, food]}
        navStack={[]}
        gridSize="2x3"
        dwell={idleDwell}
        onSelect={vi.fn()}
        onBack={vi.fn()}
      />,
    )
    expect(screen.getByText('More')).toBeInTheDocument()
    expect(screen.getByText('Food')).toBeInTheDocument()
    expect(screen.queryByText('Back')).toBeNull()
  })

  it('renders a Back cell when navStack is non-empty', () => {
    render(
      <AacGrid
        items={food.children!}
        navStack={[food]}
        gridSize="2x3"
        dwell={idleDwell}
        onSelect={vi.fn()}
        onBack={vi.fn()}
      />,
    )
    expect(screen.getByText('Back')).toBeInTheDocument()
    expect(screen.getByText('Apple')).toBeInTheDocument()
  })

  it('calls onSelect when a cell is clicked', () => {
    const onSelect = vi.fn()
    const onBack = vi.fn()
    render(
      <AacGrid
        items={[more]}
        navStack={[]}
        gridSize="2x3"
        dwell={idleDwell}
        onSelect={onSelect}
        onBack={onBack}
      />,
    )
    fireEvent.click(screen.getByText('More'))
    expect(onSelect).toHaveBeenCalledWith(more)
    expect(onBack).not.toHaveBeenCalled()
  })

  it('calls onBack when the Back cell is clicked', () => {
    const onSelect = vi.fn()
    const onBack = vi.fn()
    render(
      <AacGrid
        items={food.children!}
        navStack={[food]}
        gridSize="2x3"
        dwell={idleDwell}
        onSelect={onSelect}
        onBack={onBack}
      />,
    )
    fireEvent.click(screen.getByText('Back'))
    expect(onBack).toHaveBeenCalled()
    expect(onSelect).not.toHaveBeenCalled()
  })

  it('passes dwell progress to the active cell only', () => {
    render(
      <AacGrid
        items={[more, food]}
        navStack={[]}
        gridSize="2x3"
        dwell={{ activeId: 'more', progress: 0.7, fired: false }}
        onSelect={vi.fn()}
        onBack={vi.fn()}
      />,
    )
    const moreBtn = screen.getByLabelText('More')
    expect(moreBtn.className).toContain('border-brand-200')
    const foodBtn = screen.getByLabelText('Food, category')
    expect(foodBtn.className).not.toContain('border-brand-200')
  })
})
