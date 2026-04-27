import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { cancel, getDefaultEnglishVoice, listVoices, onVoicesChanged, speak } from './tts'

interface MockUtterance {
  text: string
  voice?: SpeechSynthesisVoice
  rate: number
  pitch: number
  volume: number
}

let utterances: MockUtterance[]
let voicesList: SpeechSynthesisVoice[]
let voicesChangedHandlers: Array<() => void>

function makeVoice(name: string, lang: string, isDefault = false): SpeechSynthesisVoice {
  return {
    name,
    lang,
    default: isDefault,
    localService: true,
    voiceURI: name,
  } as SpeechSynthesisVoice
}

beforeEach(() => {
  utterances = []
  voicesList = []
  voicesChangedHandlers = []

  const synth = {
    speak: (u: MockUtterance) => {
      utterances.push(u)
    },
    cancel: vi.fn(() => {
      utterances = []
    }),
    getVoices: () => voicesList,
    addEventListener: (ev: string, cb: () => void) => {
      if (ev === 'voiceschanged') voicesChangedHandlers.push(cb)
    },
    removeEventListener: (ev: string, cb: () => void) => {
      if (ev === 'voiceschanged') {
        voicesChangedHandlers = voicesChangedHandlers.filter((h) => h !== cb)
      }
    },
    speaking: false,
    pending: false,
    paused: false,
  }
  vi.stubGlobal('speechSynthesis', synth)
  vi.stubGlobal(
    'SpeechSynthesisUtterance',
    class {
      text: string
      voice?: SpeechSynthesisVoice
      rate = 1
      pitch = 1
      volume = 1
      constructor(text: string) {
        this.text = text
      }
    },
  )
})

afterEach(() => {
  vi.unstubAllGlobals()
})

describe('tts.speak', () => {
  it('queues an utterance with the given text', () => {
    speak('Hello')
    expect(utterances).toHaveLength(1)
    expect(utterances[0]?.text).toBe('Hello')
  })

  it('uses the voice matching the supplied voiceId', () => {
    voicesList = [makeVoice('Daniel', 'en-GB'), makeVoice('Karen', 'en-AU')]
    speak('Hello', 'Karen')
    expect(utterances[0]?.voice?.name).toBe('Karen')
  })

  it('falls back to no voice when voiceId does not match', () => {
    voicesList = [makeVoice('Daniel', 'en-GB')]
    speak('Hello', 'NonExistent')
    expect(utterances[0]?.voice).toBeUndefined()
  })

  it('does nothing when text is empty', () => {
    speak('')
    speak('   ')
    expect(utterances).toHaveLength(0)
  })
})

describe('tts.cancel', () => {
  it('cancels the queue', () => {
    speak('one')
    speak('two')
    cancel()
    expect(utterances).toHaveLength(0)
  })
})

describe('tts.listVoices', () => {
  it('returns the current voices', () => {
    voicesList = [makeVoice('A', 'en-US'), makeVoice('B', 'fr-FR')]
    expect(listVoices()).toHaveLength(2)
  })
})

describe('tts.onVoicesChanged', () => {
  it('subscribes and unsubscribes', () => {
    const cb = vi.fn()
    const off = onVoicesChanged(cb)
    expect(voicesChangedHandlers).toHaveLength(1)
    voicesChangedHandlers[0]?.()
    expect(cb).toHaveBeenCalledTimes(1)
    off()
    expect(voicesChangedHandlers).toHaveLength(0)
  })
})

describe('tts.getDefaultEnglishVoice', () => {
  it('prefers a voice marked default in en-*', () => {
    voicesList = [
      makeVoice('Karen', 'en-AU'),
      makeVoice('Daniel', 'en-GB', true),
      makeVoice('Amelie', 'fr-FR', true),
    ]
    expect(getDefaultEnglishVoice()?.name).toBe('Daniel')
  })

  it('falls back to the first en-* voice if none marked default', () => {
    voicesList = [makeVoice('Amelie', 'fr-FR'), makeVoice('Karen', 'en-AU')]
    expect(getDefaultEnglishVoice()?.name).toBe('Karen')
  })

  it('returns undefined when no English voices are available', () => {
    voicesList = [makeVoice('Amelie', 'fr-FR')]
    expect(getDefaultEnglishVoice()).toBeUndefined()
  })
})
