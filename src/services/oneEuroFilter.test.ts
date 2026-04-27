import { describe, expect, it } from 'vitest'
import { createOneEuro2D } from './oneEuroFilter'

describe('createOneEuro2D', () => {
  it('passes the first sample through unchanged', () => {
    const f = createOneEuro2D({ minCutoff: 1, beta: 0, dCutoff: 1 })
    const out = f.filter({ x: 100, y: 200 }, 0)
    expect(out.x).toBeCloseTo(100)
    expect(out.y).toBeCloseTo(200)
  })

  it('reduces variance on a noisy stationary input', () => {
    const f = createOneEuro2D({ minCutoff: 1, beta: 0, dCutoff: 1 })
    let sumSq = 0
    let sumIn = 0
    const samples: number[] = []
    for (let i = 0; i < 100; i += 1) {
      const noise = (Math.sin(i * 1.7) + Math.cos(i * 0.3)) * 5
      const x = 100 + noise
      sumIn += x
      sumSq += x * x
      const out = f.filter({ x, y: 0 }, i * (1000 / 60))
      samples.push(out.x)
    }
    const count = samples.length
    const inMean = sumIn / count
    const inVar = sumSq / count - inMean * inMean
    const outMean = samples.reduce((a, b) => a + b, 0) / count
    const outVar = samples.reduce((a, b) => a + (b - outMean) ** 2, 0) / count
    expect(outVar).toBeLessThan(inVar / 2)
  })

  it('tracks a slow ramp without large lag', () => {
    const f = createOneEuro2D({ minCutoff: 1, beta: 0.7, dCutoff: 1 })
    let last = { x: 0, y: 0 }
    for (let i = 0; i < 60; i += 1) {
      last = f.filter({ x: i, y: 0 }, i * (1000 / 60))
    }
    expect(last.x).toBeGreaterThan(50)
  })
})
