import type { PermissionState } from '@capacitor/core'
import type { SoundLevel, SoundPermissionStatus, SoundPlugin, SoundStartOptions } from './definitions'

import { WebPlugin } from '@capacitor/core'

const MAX_AMPLITUDE = 32767
const REFERENCE_AMPLITUDE = 2700
const DEFAULT_INTERVAL_MS = 250
const MIN_INTERVAL_MS = 50
const MAX_INTERVAL_MS = 5000

interface PermissionStatusLike {
  state: PermissionState
}

interface PermissionsLike {
  query: (descriptor: { name: PermissionName }) => Promise<PermissionStatusLike>
}

interface MediaTrackLike {
  stop: () => void
  addEventListener?: (type: string, listener: () => void) => void
}

interface MediaStreamLike {
  getTracks: () => MediaTrackLike[]
}

interface MediaDevicesLike {
  getUserMedia: (constraints: MediaStreamConstraints) => Promise<MediaStreamLike>
}

interface NavigatorLike {
  permissions?: PermissionsLike
  mediaDevices?: MediaDevicesLike
}

interface AudioContextLike {
  createMediaStreamSource: (stream: MediaStreamLike) => { connect: (node: unknown) => void, disconnect: () => void }
  createAnalyser: () => {
    fftSize: number
    getFloatTimeDomainData: (data: Float32Array) => void
  }
  close: () => Promise<void>
  resume?: () => Promise<void>
}

type AudioContextConstructor = new () => AudioContextLike

interface GlobalLike {
  AudioContext?: AudioContextConstructor
  webkitAudioContext?: AudioContextConstructor
  navigator?: NavigatorLike
}

const globalObject = globalThis as unknown as GlobalLike

function getErrorMessage(error: unknown): string {
  return error instanceof Error ? error.message : String(error)
}

export function amplitudeToDecibels(amplitude: number): number {
  return 20 * Math.log10(amplitude / REFERENCE_AMPLITUDE)
}

export function peakToAmplitude(peak: number): number {
  const clamped = Math.min(1, Math.max(0, Number.isFinite(peak) ? peak : 0))
  return Math.round(clamped * MAX_AMPLITUDE)
}

export function sampleInterval(interval?: number): number {
  if (interval === undefined || !Number.isFinite(interval)) return DEFAULT_INTERVAL_MS
  return Math.min(MAX_INTERVAL_MS, Math.max(MIN_INTERVAL_MS, Math.round(interval)))
}

function getAudioContextConstructor(): AudioContextConstructor | undefined {
  return globalObject.AudioContext ?? globalObject.webkitAudioContext
}

export class SoundWeb extends WebPlugin implements SoundPlugin {
  private stream: MediaStreamLike | undefined
  private context: AudioContextLike | undefined
  private source: { disconnect: () => void } | undefined
  private timer: ReturnType<typeof setInterval> | undefined

  async checkPermissions(): Promise<SoundPermissionStatus> {
    return { microphone: (await this.queryPermission()) ?? 'prompt' }
  }

  async requestPermissions(): Promise<SoundPermissionStatus> {
    const current = await this.queryPermission()
    if (current === 'granted') return { microphone: 'granted' }

    const mediaDevices = globalObject.navigator?.mediaDevices
    if (typeof mediaDevices?.getUserMedia !== 'function')
      throw this.unavailable('Microphone access is not available in this browser.')

    try {
      const stream = await mediaDevices.getUserMedia({ audio: true })
      for (const track of stream.getTracks()) track.stop()
      const updated = await this.queryPermission()
      return { microphone: updated === 'denied' ? 'denied' : 'granted' }
    }
    catch (error) {
      const name = error instanceof Error ? error.name : ''
      if (name === 'NotAllowedError' || name === 'SecurityError') return { microphone: 'denied' }
      throw error
    }
  }

  async start(options?: SoundStartOptions): Promise<void> {
    if (this.timer) return

    const mediaDevices = globalObject.navigator?.mediaDevices
    const AudioContextConstructor = getAudioContextConstructor()
    if (typeof mediaDevices?.getUserMedia !== 'function' || !AudioContextConstructor)
      throw this.unavailable('Microphone access is not available in this browser.')

    let stream: MediaStreamLike | undefined
    let context: AudioContextLike | undefined

    try {
      stream = await mediaDevices.getUserMedia({ audio: true })
      context = new AudioContextConstructor()
      const analyser = context.createAnalyser()
      analyser.fftSize = 2048
      const source = context.createMediaStreamSource(stream)
      source.connect(analyser)

      this.stream = stream
      this.context = context
      this.source = source
      await context.resume?.()

      const samples = new Float32Array(analyser.fftSize)
      this.timer = setInterval(() => {
        analyser.getFloatTimeDomainData(samples)
        let peak = 0
        for (const sample of samples) {
          const value = Math.abs(sample)
          if (value > peak) peak = value
        }

        const amplitude = peakToAmplitude(peak)
        const decibels = amplitudeToDecibels(amplitude)
        if (!Number.isFinite(decibels)) return

        const event: SoundLevel = {
          amplitude,
          decibels,
          timestamp: Date.now(),
        }
        this.notifyListeners('soundLevel', event, true)
      }, sampleInterval(options?.interval))

      for (const track of stream.getTracks()) {
        track.addEventListener?.('ended', () => {
          this.cleanup()
        })
      }
    }
    catch (error) {
      for (const track of stream?.getTracks() ?? []) track.stop()
      await context?.close().catch(() => {})
      this.cleanup()
      throw new Error(`Unable to start the sound meter: ${getErrorMessage(error)}`, { cause: error })
    }
  }

  async stop(): Promise<void> {
    this.cleanup()
  }

  async removeAllListeners(): Promise<void> {
    this.cleanup()
    return super.removeAllListeners()
  }

  private cleanup(): void {
    if (this.timer) clearInterval(this.timer)
    this.timer = undefined

    this.source?.disconnect()
    this.source = undefined

    for (const track of this.stream?.getTracks() ?? []) track.stop()
    this.stream = undefined

    this.context?.close().catch(() => {})
    this.context = undefined
  }

  private async queryPermission(): Promise<PermissionState | undefined> {
    const permissions = globalObject.navigator?.permissions
    if (typeof permissions?.query !== 'function') return undefined

    try {
      const status = await permissions.query({ name: 'microphone' })
      return status.state
    }
    catch {
      return undefined
    }
  }
}
