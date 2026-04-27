export interface OneEuroParams {
  minCutoff: number
  beta: number
  dCutoff: number
}

interface AxisState {
  hasPrev: boolean
  prevValue: number
  prevDeriv: number
  prevTimestamp: number
}

function alpha(cutoff: number, dt: number): number {
  const tau = 1 / (2 * Math.PI * cutoff)
  return 1 / (1 + tau / dt)
}

function lowpass(prev: number, value: number, a: number): number {
  return a * value + (1 - a) * prev
}

function makeAxis(): AxisState {
  return { hasPrev: false, prevValue: 0, prevDeriv: 0, prevTimestamp: 0 }
}

function filterAxis(state: AxisState, value: number, ts: number, p: OneEuroParams): number {
  if (!state.hasPrev) {
    state.hasPrev = true
    state.prevValue = value
    state.prevDeriv = 0
    state.prevTimestamp = ts
    return value
  }
  const dt = Math.max(1e-3, (ts - state.prevTimestamp) / 1000)
  const dx = (value - state.prevValue) / dt
  const aD = alpha(p.dCutoff, dt)
  const dxHat = lowpass(state.prevDeriv, dx, aD)
  const cutoff = p.minCutoff + p.beta * Math.abs(dxHat)
  const aX = alpha(cutoff, dt)
  const xHat = lowpass(state.prevValue, value, aX)

  state.prevValue = xHat
  state.prevDeriv = dxHat
  state.prevTimestamp = ts
  return xHat
}

export function createOneEuro2D(params: OneEuroParams) {
  const sx = makeAxis()
  const sy = makeAxis()
  return {
    filter(point: { x: number; y: number }, timestampMs: number): { x: number; y: number } {
      return {
        x: filterAxis(sx, point.x, timestampMs, params),
        y: filterAxis(sy, point.y, timestampMs, params),
      }
    },
    reset() {
      sx.hasPrev = false
      sy.hasPrev = false
    },
  }
}
