import { expect, test } from '@playwright/test'

declare global {
  interface Window {
    __nuintalker_pushGaze?: (x: number, y: number) => void
    __nuintalker_speakLog?: string[]
  }
}

test.describe('dwell-to-speak golden path', () => {
  test.beforeEach(async ({ page, context }) => {
    await context.grantPermissions(['camera', 'microphone'])

    // Pre-seed IndexedDB so the home screen renders without onboarding,
    // and stub speechSynthesis so we can assert what was spoken.
    await page.addInitScript(() => {
      window.__nuintalker_speakLog = []
      const log = window.__nuintalker_speakLog
      class StubUtterance {
        text: string
        voice: SpeechSynthesisVoice | null = null
        rate = 1
        pitch = 1
        volume = 1
        constructor(text: string) {
          this.text = text
        }
      }
      const synth = {
        speak(u: { text: string }) {
          log.push(u.text)
        },
        cancel() {
          /* noop */
        },
        getVoices() {
          return []
        },
        addEventListener() {
          /* noop */
        },
        removeEventListener() {
          /* noop */
        },
        speaking: false,
        pending: false,
        paused: false,
      }
      Object.defineProperty(window, 'speechSynthesis', { value: synth, configurable: true })
      Object.defineProperty(window, 'SpeechSynthesisUtterance', {
        value: StubUtterance,
        configurable: true,
      })
    })

    await page.goto('/')

    // Mark a profile so the route guard lets us into Home.
    await page.evaluate(async () => {
      const setActive = await new Promise<((id: string) => Promise<void>) | null>((resolve) => {
        const tryGet = () => {
          const w = window as unknown as { __nuintalker_setActive?: (id: string) => Promise<void> }
          if (w.__nuintalker_setActive) resolve(w.__nuintalker_setActive)
          else setTimeout(tryGet, 50)
        }
        setTimeout(() => resolve(null), 2000)
        tryGet()
      })
      if (setActive) await setActive('default')
    })

    // Navigate to Home now that the profile guard will pass.
    await page.goto('/')
  })

  test('selecting "More" via dwell speaks it and adds to the sentence bar', async ({ page }) => {
    await page.waitForSelector('[data-cell-id="more"]', { timeout: 15_000 })

    const cell = page.locator('[data-cell-id="more"]')
    const box = await cell.boundingBox()
    expect(box).toBeTruthy()
    if (!box) throw new Error('cell box missing')

    const cx = box.x + box.width / 2
    const cy = box.y + box.height / 2

    // Push gaze for longer than dwellMs (default 800 ms) at ~30 Hz.
    for (let i = 0; i < 40; i += 1) {
      await page.evaluate(({ x, y }) => window.__nuintalker_pushGaze?.(x, y), {
        x: cx,
        y: cy,
      })
      await page.waitForTimeout(33)
    }

    // The TTS spy should have been called with "More".
    const spoken = await page.evaluate(() => window.__nuintalker_speakLog ?? [])
    expect(spoken).toContain('More')

    // The sentence bar should contain "More".
    await expect(page.getByTestId('sentence-words')).toContainText('More')
  })
})
