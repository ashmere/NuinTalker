import { expect, test } from '@playwright/test'

declare global {
  interface Window {
    __nuintalker_pushGaze?: (x: number, y: number) => void
    __nuintalker_speakLog?: string[]
    __nuintalker_setActive?: (id: string) => Promise<void>
  }
}

const TINY_OBF = {
  format: 'open-board-0.1',
  id: 'e2e-import',
  name: 'E2E Import',
  buttons: [
    { id: 'btn-hello', label: 'Hello', vocalization: 'Hello there' },
    { id: 'btn-bye', label: 'Bye' },
  ],
  grid: { rows: 1, columns: 2, order: [['btn-hello', 'btn-bye']] },
}

test.describe('OBF import end-to-end', () => {
  test.beforeEach(async ({ page, context }) => {
    await context.grantPermissions(['camera', 'microphone'])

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
    // Seed a profile so the route guard lets us through.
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
    await page.goto('/')
  })

  test('imports a .obf, switches to it, and speaks an imported word', async ({ page }) => {
    // Navigate to settings.
    await page.goto('/settings')
    await page.waitForLoadState('networkidle')
    const fileInput = page.locator('input[type="file"]').first()
    await fileInput.waitFor({ state: 'attached', timeout: 15_000 })
    await fileInput.setInputFiles({
      name: 'tiny.obf',
      mimeType: 'application/json',
      buffer: Buffer.from(JSON.stringify(TINY_OBF), 'utf8'),
    })
    // After import, the success message should appear and the imported board
    // should be visible in the imported boards list.
    await expect(page.getByText(/Imported.*E2E Import/)).toBeVisible({ timeout: 10_000 })
    // Return to home; the loader should switch to the imported vocabulary.
    await page.goto('/')

    // The home grid should now render the imported buttons.
    const helloCell = page.locator('[data-cell-id="btn-hello"]')
    await expect(helloCell).toBeVisible({ timeout: 15_000 })

    const box = await helloCell.boundingBox()
    if (!box) throw new Error('hello cell box missing')
    const cx = box.x + box.width / 2
    const cy = box.y + box.height / 2

    // Push gaze for longer than dwellMs.
    for (let i = 0; i < 40; i += 1) {
      await page.evaluate(({ x, y }) => window.__nuintalker_pushGaze?.(x, y), {
        x: cx,
        y: cy,
      })
      await page.waitForTimeout(33)
    }

    const spoken = await page.evaluate(() => window.__nuintalker_speakLog ?? [])
    expect(spoken).toContain('Hello there')
    await expect(page.getByTestId('sentence-words')).toContainText('Hello there')
  })
})
