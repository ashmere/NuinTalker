import { describe, expect, it, vi } from 'vitest'
import { asAppPath } from './path'

describe('asAppPath', () => {
  it('returns the input unchanged when BASE_URL is "/"', () => {
    // Default test BASE_URL is '/'.
    expect(asAppPath('/configs/toddler.yaml')).toBe('/configs/toddler.yaml')
    expect(asAppPath('/symbols/more.svg')).toBe('/symbols/more.svg')
  })

  it('passes through imported:// and http(s):// URLs', () => {
    expect(asAppPath('imported://abc')).toBe('imported://abc')
    expect(asAppPath('https://example.com/x.png')).toBe('https://example.com/x.png')
    expect(asAppPath('http://localhost/y')).toBe('http://localhost/y')
  })

  it('prepends a non-root BASE_URL when the input starts with /', () => {
    vi.stubEnv('BASE_URL', '/NuinTalker/')
    expect(asAppPath('/configs/toddler.yaml')).toBe('/NuinTalker/configs/toddler.yaml')
    expect(asAppPath('/symbols/stop.png')).toBe('/NuinTalker/symbols/stop.png')
    vi.unstubAllEnvs()
  })

  it('is idempotent — does not double-prepend', () => {
    vi.stubEnv('BASE_URL', '/NuinTalker/')
    const once = asAppPath('/configs/toddler.yaml')
    expect(asAppPath(once)).toBe(once)
    vi.unstubAllEnvs()
  })

  it('handles inputs without a leading slash', () => {
    vi.stubEnv('BASE_URL', '/NuinTalker/')
    expect(asAppPath('models/face_landmarker.task')).toBe('/NuinTalker/models/face_landmarker.task')
    vi.unstubAllEnvs()
  })
})
