import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { useSentenceStore } from './sentenceStore'
import * as tts from '@/services/tts'
import * as persistence from '@/services/persistence'

beforeEach(() => {
  useSentenceStore.setState({ words: [] })
  vi.spyOn(tts, 'speak').mockImplementation(() => {})
  vi.spyOn(persistence, 'setSentenceDraft').mockResolvedValue(undefined)
})

afterEach(() => {
  vi.restoreAllMocks()
})

describe('sentenceStore', () => {
  it('appends words and persists', () => {
    useSentenceStore.getState().append('I')
    useSentenceStore.getState().append('want')
    expect(useSentenceStore.getState().words).toEqual(['I', 'want'])
    expect(persistence.setSentenceDraft).toHaveBeenCalledWith(['I', 'want'])
  })

  it('clears and persists empty', () => {
    useSentenceStore.getState().append('Hi')
    useSentenceStore.getState().clear()
    expect(useSentenceStore.getState().words).toEqual([])
    expect(persistence.setSentenceDraft).toHaveBeenLastCalledWith([])
  })

  it('speakAll concatenates words and calls speak', () => {
    useSentenceStore.getState().hydrate(['I', 'want', 'More'])
    useSentenceStore.getState().speakAll('Karen')
    expect(tts.speak).toHaveBeenCalledWith('I want More', 'Karen')
  })

  it('speakAll is a no-op when empty', () => {
    useSentenceStore.getState().speakAll()
    expect(tts.speak).not.toHaveBeenCalled()
  })

  it('hydrate replaces words without persisting', () => {
    useSentenceStore.getState().hydrate(['old', 'words'])
    expect(useSentenceStore.getState().words).toEqual(['old', 'words'])
    expect(persistence.setSentenceDraft).not.toHaveBeenCalled()
  })
})
