import { create } from 'zustand'
import { speak } from '@/services/tts'
import { setSentenceDraft } from '@/services/persistence'

interface SentenceState {
  words: string[]
  append(word: string): void
  clear(): void
  speakAll(voiceId?: string | null): void
  hydrate(words: string[]): void
}

function persist(words: string[]) {
  void setSentenceDraft(words)
}

export const useSentenceStore = create<SentenceState>((set, get) => ({
  words: [],
  append: (word) => {
    const next = [...get().words, word]
    set({ words: next })
    persist(next)
  },
  clear: () => {
    set({ words: [] })
    persist([])
  },
  speakAll: (voiceId) => {
    const text = get().words.join(' ')
    if (text.length === 0) return
    speak(text, voiceId ?? undefined)
  },
  hydrate: (words) => set({ words }),
}))
