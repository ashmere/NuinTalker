import { describe, expect, it, vi } from 'vitest'
import { fireEvent, render, screen } from '@testing-library/react'
import { SentenceBar } from './SentenceBar'

const idle = { activeId: null, progress: 0, fired: false }

describe('SentenceBar', () => {
  it('renders the words', () => {
    render(
      <SentenceBar
        words={['I', 'want', 'More']}
        dwell={idle}
        onSpeakAll={vi.fn()}
        onClear={vi.fn()}
      />,
    )
    expect(screen.getByText('I')).toBeInTheDocument()
    expect(screen.getByText('want')).toBeInTheDocument()
    expect(screen.getByText('More')).toBeInTheDocument()
  })

  it('shows a placeholder when no words', () => {
    render(<SentenceBar words={[]} dwell={idle} onSpeakAll={vi.fn()} onClear={vi.fn()} />)
    expect(screen.getByText('…')).toBeInTheDocument()
  })

  it('fires onSpeakAll and onClear via click fallback', () => {
    const onSpeakAll = vi.fn()
    const onClear = vi.fn()
    render(<SentenceBar words={['Hi']} dwell={idle} onSpeakAll={onSpeakAll} onClear={onClear} />)
    fireEvent.click(screen.getByLabelText('Speak the full sentence'))
    fireEvent.click(screen.getByLabelText('Clear the sentence'))
    expect(onSpeakAll).toHaveBeenCalled()
    expect(onClear).toHaveBeenCalled()
  })
})
