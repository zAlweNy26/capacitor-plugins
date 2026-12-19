import type { PermissionState } from '@capacitor/core'
import type { SoundLevel } from '../definitions'

import { afterEach, describe, expect, it, vi } from 'vitest'
import { amplitudeToDecibels, peakToAmplitude, sampleInterval, SoundWeb } from '../web'

class FakeTrack {
  stop = vi.fn()
  addEventListener = vi.fn()
}

class FakeStream {
  tracks = [new FakeTrack()]

  getTracks = () => this.tracks
}

class FakeAnalyser {
  fftSize = 0
  samples = new Float32Array(2048)

  getFloatTimeDomainData(data: Float32Array): void {
    data.set(this.samples.subarray(0, data.length))
  }
}

class FakeAudioContext {
  static instances: FakeAudioContext[] = []

  analyser = new FakeAnalyser()
  source = { connect: vi.fn(), disconnect: vi.fn() }
  close = vi.fn().mockResolvedValue(undefined)
  resume = vi.fn().mockResolvedValue(undefined)

  constructor() {
    FakeAudioContext.instances.push(this)
  }

  createMediaStreamSource = vi.fn(() => this.source)
  createAnalyser = vi.fn(() => this.analyser)
}

function setupNavigator(permission: PermissionState = 'prompt') {
  const stream = new FakeStream()
  const getUserMedia = vi.fn().mockResolvedValue(stream)
  const query = vi.fn().mockResolvedValue({ state: permission })
  vi.stubGlobal('navigator', {
    permissions: { query },
    mediaDevices: { getUserMedia },
  })
  return { stream, getUserMedia, query }
}

describe('sound web', () => {
  afterEach(() => {
    vi.useRealTimers()
    vi.unstubAllGlobals()
    FakeAudioContext.instances = []
  })

  it('converts peak amplitude and decibels using the legacy scale', () => {
    expect(peakToAmplitude(0.5)).toBe(16384)
    expect(peakToAmplitude(2)).toBe(32767)
    expect(peakToAmplitude(-0.25)).toBe(0)
    expect(amplitudeToDecibels(2700)).toBe(0)
    expect(amplitudeToDecibels(16384)).toBeCloseTo(15.661, 3)
  })

  it('reports granted permissions from the Permissions API', async () => {
    const { query } = setupNavigator('granted')
    const plugin = new SoundWeb()

    await expect(plugin.checkPermissions()).resolves.toEqual({ microphone: 'granted' })
    expect(query).toHaveBeenCalledWith({ name: 'microphone' })
  })

  it('prompts when the Permissions API is unavailable', async () => {
    vi.stubGlobal('navigator', {})
    const plugin = new SoundWeb()

    await expect(plugin.checkPermissions()).resolves.toEqual({ microphone: 'prompt' })
  })

  it('requests microphone permission through getUserMedia', async () => {
    const { stream, getUserMedia } = setupNavigator('prompt')
    const plugin = new SoundWeb()

    await expect(plugin.requestPermissions()).resolves.toEqual({ microphone: 'granted' })
    expect(getUserMedia).toHaveBeenCalledWith({ audio: true })
    expect(stream.tracks[0]!.stop).toHaveBeenCalledOnce()
  })

  it('reports denied when microphone permission is rejected', async () => {
    const error = new Error('Permission denied')
    error.name = 'NotAllowedError'
    vi.stubGlobal('navigator', {
      mediaDevices: { getUserMedia: vi.fn().mockRejectedValue(error) },
    })
    const plugin = new SoundWeb()

    await expect(plugin.requestPermissions()).resolves.toEqual({ microphone: 'denied' })
  })

  it('fails clearly when microphone APIs are unavailable', async () => {
    vi.stubGlobal('navigator', {})
    const plugin = new SoundWeb()

    await expect(plugin.checkPermissions()).resolves.toEqual({ microphone: 'prompt' })
    await expect(plugin.requestPermissions()).rejects.toThrow('not available')
    await expect(plugin.start()).rejects.toThrow('not available')
  })

  it('emits a sound level every 250 ms and stops cleanly', async () => {
    vi.useFakeTimers()
    vi.setSystemTime(new Date('2026-01-02T03:04:05.000Z'))
    const { stream } = setupNavigator('granted')
    vi.stubGlobal('AudioContext', FakeAudioContext)
    const plugin = new SoundWeb()
    const listener = vi.fn<(event: SoundLevel) => void>()
    await plugin.addListener('soundLevel', listener)

    await plugin.start()
    await plugin.start()
    const context = FakeAudioContext.instances[0]!
    context.analyser.samples[0] = 0.5
    context.analyser.samples[1] = -0.25

    await vi.advanceTimersByTimeAsync(250)

    expect(FakeAudioContext.instances).toHaveLength(1)
    expect(context.source.connect).toHaveBeenCalledWith(context.analyser)
    expect(listener).toHaveBeenCalledOnce()
    expect(listener).toHaveBeenCalledWith({
      amplitude: 16384,
      decibels: 20 * Math.log10(16384 / 2700),
      timestamp: Date.now(),
    })

    await vi.advanceTimersByTimeAsync(250)
    expect(listener).toHaveBeenCalledTimes(2)

    await plugin.stop()
    await plugin.stop()
    await vi.advanceTimersByTimeAsync(500)

    expect(listener).toHaveBeenCalledTimes(2)
    expect(stream.tracks[0]!.stop).toHaveBeenCalled()
    expect(context.close).toHaveBeenCalled()
  })

  it('keeps the reading interval between 50 ms and 5 s, 250 ms by default', () => {
    expect(sampleInterval()).toBe(250)
    expect(sampleInterval(Number.NaN)).toBe(250)
    expect(sampleInterval(100)).toBe(100)
    expect(sampleInterval(120.4)).toBe(120)
    expect(sampleInterval(10)).toBe(50)
    expect(sampleInterval(60_000)).toBe(5000)
  })

  it('emits a sound level at the interval passed to start', async () => {
    vi.useFakeTimers()
    setupNavigator('granted')
    vi.stubGlobal('AudioContext', FakeAudioContext)
    const plugin = new SoundWeb()
    const listener = vi.fn()
    await plugin.addListener('soundLevel', listener)

    await plugin.start({ interval: 10 })
    FakeAudioContext.instances[0]!.analyser.samples[0] = 0.5

    await vi.advanceTimersByTimeAsync(49)
    expect(listener).not.toHaveBeenCalled()
    await vi.advanceTimersByTimeAsync(1)
    expect(listener).toHaveBeenCalledOnce()
    await vi.advanceTimersByTimeAsync(50)
    expect(listener).toHaveBeenCalledTimes(2)
    await plugin.stop()
  })

  it('skips non-finite readings when the input is silent', async () => {
    vi.useFakeTimers()
    setupNavigator('granted')
    vi.stubGlobal('AudioContext', FakeAudioContext)
    const plugin = new SoundWeb()
    const listener = vi.fn()
    await plugin.addListener('soundLevel', listener)

    await plugin.start()
    await vi.advanceTimersByTimeAsync(250)

    expect(listener).not.toHaveBeenCalled()
    await plugin.stop()
  })

  it('stops capturing when all listeners are removed', async () => {
    vi.useFakeTimers()
    const { stream } = setupNavigator('granted')
    vi.stubGlobal('AudioContext', FakeAudioContext)
    const plugin = new SoundWeb()
    await plugin.addListener('soundLevel', vi.fn())

    await plugin.start()
    await plugin.removeAllListeners()
    const context = FakeAudioContext.instances[0]!
    await vi.advanceTimersByTimeAsync(250)

    expect(stream.tracks[0]!.stop).toHaveBeenCalled()
    expect(context.close).toHaveBeenCalled()
  })
})
