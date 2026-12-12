import { afterEach, describe, expect, it, vi } from 'vitest'

import { SystemInfoWeb } from '../web'

vi.mock('platform', () => ({
  default: {
    os: {
      family: 'Fallback OS',
      version: '1.0',
    },
    product: 'Fallback Product',
    manufacturer: 'Fallback Manufacturer',
  },
}))

describe('systeminfo web', () => {
  afterEach(() => {
    vi.useRealTimers()
    vi.unstubAllGlobals()
  })

  it('merges browser and high entropy user agent data', async () => {
    vi.stubGlobal('NDEFReader', class {})
    vi.stubGlobal('navigator', {
      bluetooth: {},
      connection: { type: 'wifi' },
      deviceMemory: 8,
      geolocation: {},
      getGamepads: () => [],
      hardwareConcurrency: 4,
      languages: ['en-US', 'it-IT'],
      maxTouchPoints: 5,
      mediaDevices: {
        enumerateDevices: vi.fn().mockResolvedValue([
          { kind: 'videoinput' },
          { kind: 'audioinput' },
          { kind: 'audiooutput' },
        ]),
      },
      storage: {
        estimate: vi.fn().mockResolvedValue({ quota: 10 * 1024 ** 3 }),
      },
      userAgentData: {
        getHighEntropyValues: vi.fn().mockResolvedValue({
          architecture: 'arm',
          bitness: '64',
          model: 'Pixel 8',
          platform: 'Android',
          platformVersion: '14.0.0',
        }),
      },
    })

    const info = await new SystemInfoWeb().getInfos()

    expect(info).toMatchObject({
      osName: 'Android',
      osVersion: '14.0.0',
      sdkVersion: 34,
      sdkName: 'Upside Down Cake',
      modelID: 'Pixel 8',
      supportedABIs: ['arm64-v8a'],
      brandName: 'Fallback Product',
      manufacturer: 'Fallback Manufacturer',
      totalRAM: 8 * 1024 ** 3,
      totalHDD: 10 * 1024 ** 3,
      totalCores: 4,
      locales: ['en-US', 'it-IT'],
    })
    expect(info.features).toEqual(expect.arrayContaining([
      'nfc',
      'bluetooth',
      'bluetoothLowEnergy',
      'gps',
      'touchscreen',
      'gamepad',
      'wifi',
      'camera',
      'microphone',
      'speaker',
    ]))
    expect(info.features).not.toContain('ethernet')
  })

  it('falls back to the platform package without user agent data', async () => {
    vi.stubGlobal('navigator', {
      hardwareConcurrency: 2,
      language: 'it-IT',
    })

    const info = await new SystemInfoWeb().getInfos()

    expect(info).toMatchObject({
      osName: 'Fallback OS',
      osVersion: '1.0',
      brandName: 'Fallback Product',
      manufacturer: 'Fallback Manufacturer',
      totalRAM: 0,
      totalHDD: 0,
      totalCores: 2,
      locales: ['it-IT'],
    })
    expect(info.sdkVersion).toBeUndefined()
    expect(info.supportedABIs).toBeUndefined()
  })

  it('does not crash without a navigator', async () => {
    vi.stubGlobal('navigator', undefined)

    const info = await new SystemInfoWeb().getInfos()

    expect(info).toMatchObject({
      osName: 'Fallback OS',
      totalRAM: 0,
      totalHDD: 0,
      totalCores: 1,
      locales: ['Unknown'],
      features: [],
    })
  })

  it('swallows storage estimate failures', async () => {
    vi.stubGlobal('navigator', {
      storage: {
        estimate: vi.fn().mockRejectedValue(new Error('denied')),
      },
    })

    const info = await new SystemInfoWeb().getInfos()

    expect(info.totalHDD).toBe(0)
  })

  it('detects ethernet from the network information API', async () => {
    vi.stubGlobal('navigator', {
      connection: { type: 'ethernet' },
    })

    const info = await new SystemInfoWeb().getInfos()

    expect(info.features).toEqual(['ethernet'])
  })

  it('emits runtime information immediately and every second', async () => {
    vi.useFakeTimers()
    let usage = 100
    vi.stubGlobal('navigator', {
      storage: {
        estimate: vi.fn().mockImplementation(async () => ({ quota: 1000, usage })),
      },
    })
    vi.stubGlobal('performance', {
      memory: {
        usedJSHeapSize: 50,
      },
    })

    const plugin = new SystemInfoWeb()
    const listener = vi.fn()
    await plugin.addListener('runtimeChange', listener)
    await plugin.start()

    expect(listener).toHaveBeenCalledWith({
      usedRAM: 50,
      usedHDD: 100,
      usedSD: 0,
    })

    usage = 200
    await vi.advanceTimersByTimeAsync(1000)
    expect(listener).toHaveBeenLastCalledWith({
      usedRAM: 50,
      usedHDD: 200,
      usedSD: 0,
    })

    await plugin.stop()
    usage = 300
    await vi.advanceTimersByTimeAsync(1000)
    expect(listener).toHaveBeenCalledTimes(2)
  })

  it('does not duplicate the runtime poll when started twice', async () => {
    vi.useFakeTimers()
    vi.stubGlobal('navigator', {
      storage: {
        estimate: vi.fn().mockResolvedValue({ quota: 1000, usage: 100 }),
      },
    })
    const plugin = new SystemInfoWeb()
    const listener = vi.fn()
    await plugin.addListener('runtimeChange', listener)
    await plugin.start()
    await plugin.start()
    listener.mockClear()

    await vi.advanceTimersByTimeAsync(1000)

    expect(listener).toHaveBeenCalledTimes(1)
  })

  it('stops polling when all listeners are removed', async () => {
    vi.useFakeTimers()
    vi.stubGlobal('navigator', {
      storage: {
        estimate: vi.fn().mockResolvedValue({ quota: 1000, usage: 100 }),
      },
    })
    const plugin = new SystemInfoWeb()
    const listener = vi.fn()
    await plugin.addListener('runtimeChange', listener)
    await plugin.start()
    listener.mockClear()
    await plugin.removeAllListeners()

    await vi.advanceTimersByTimeAsync(1000)

    expect(listener).not.toHaveBeenCalled()
  })

  it('falls back for invalid numeric values', async () => {
    vi.stubGlobal('navigator', {
      deviceMemory: Number.NaN,
      hardwareConcurrency: 0,
      storage: {
        estimate: vi.fn().mockResolvedValue({ quota: Number.POSITIVE_INFINITY, usage: -5 }),
      },
    })

    const info = await new SystemInfoWeb().getInfos()

    expect(info.totalRAM).toBe(0)
    expect(info.totalHDD).toBe(0)
    expect(info.totalCores).toBe(1)
  })

  it('falls back for invalid runtime values', async () => {
    vi.stubGlobal('navigator', {
      storage: {
        estimate: vi.fn().mockResolvedValue({ quota: 1000, usage: -5 }),
      },
    })
    vi.stubGlobal('performance', {
      memory: {
        usedJSHeapSize: Number.NaN,
      },
    })

    const plugin = new SystemInfoWeb()
    const listener = vi.fn()
    await plugin.addListener('runtimeChange', listener)
    await plugin.start()

    expect(listener).toHaveBeenCalledWith({
      usedRAM: 0,
      usedHDD: 0,
      usedSD: 0,
    })

    await plugin.stop()
  })

  it('skips overlapping runtime polls', async () => {
    vi.useFakeTimers()
    let resolveEstimate: ((value: { quota: number, usage: number }) => void) | undefined
    const estimate = vi.fn()
      .mockResolvedValueOnce({ quota: 1000, usage: 100 })
      .mockImplementationOnce(() => new Promise((resolve) => {
        resolveEstimate = resolve
      }))
    vi.stubGlobal('navigator', {
      storage: { estimate },
    })

    const plugin = new SystemInfoWeb()
    const listener = vi.fn()
    await plugin.addListener('runtimeChange', listener)
    await plugin.start()
    expect(estimate).toHaveBeenCalledTimes(1)

    await vi.advanceTimersByTimeAsync(1000)
    expect(estimate).toHaveBeenCalledTimes(2)

    await vi.advanceTimersByTimeAsync(1000)
    expect(estimate).toHaveBeenCalledTimes(2)

    resolveEstimate?.({ quota: 1000, usage: 200 })
    await vi.advanceTimersByTimeAsync(0)
    expect(listener).toHaveBeenCalledTimes(2)

    await plugin.stop()
  })
})
