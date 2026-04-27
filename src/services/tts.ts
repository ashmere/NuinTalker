function getSynth(): SpeechSynthesis | null {
  if (typeof window === 'undefined') return null
  return window.speechSynthesis ?? null
}

export function speak(text: string, voiceId?: string): void {
  const synth = getSynth()
  if (!synth) return
  const trimmed = text.trim()
  if (trimmed.length === 0) return

  const utterance = new SpeechSynthesisUtterance(trimmed)
  if (voiceId) {
    const match = synth.getVoices().find((v) => v.name === voiceId || v.voiceURI === voiceId)
    if (match) utterance.voice = match
  }
  synth.speak(utterance)
}

export function cancel(): void {
  getSynth()?.cancel()
}

export function listVoices(): SpeechSynthesisVoice[] {
  return getSynth()?.getVoices() ?? []
}

export function onVoicesChanged(cb: () => void): () => void {
  const synth = getSynth()
  if (!synth) return () => {}
  synth.addEventListener('voiceschanged', cb)
  return () => synth.removeEventListener('voiceschanged', cb)
}

export function getDefaultEnglishVoice(): SpeechSynthesisVoice | undefined {
  const voices = listVoices()
  const englishVoices = voices.filter((v) => v.lang.toLowerCase().startsWith('en'))
  if (englishVoices.length === 0) return undefined
  return englishVoices.find((v) => v.default) ?? englishVoices[0]
}
