import type { PermissionState, PluginListenerHandle } from '@capacitor/core'

export interface SoundPermissionStatus {
  /**
   * Current microphone permission state.
   */
  microphone: PermissionState
}

export interface SoundLevel {
  /**
   * Peak microphone amplitude since the previous reading, scaled to the 16-bit range 0–32767.
   */
  amplitude: number
  /**
   * Relative sound level in decibels, calculated as 20 * log10(amplitude / 2700).
   */
  decibels: number
  /**
   * Unix timestamp in milliseconds when the reading was captured.
   */
  timestamp: number
}

export interface SoundStartOptions {
  /**
   * Milliseconds between `soundLevel` events, kept between 50 and 5000. Default: 250.
   * Each event carries the peak since the previous one.
   */
  interval?: number
}

export interface SoundPlugin {
  /**
   * Check the current microphone permission state.
   */
  checkPermissions: () => Promise<SoundPermissionStatus>
  /**
   * Request microphone permission if it has not been granted yet.
   */
  requestPermissions: () => Promise<SoundPermissionStatus>
  /**
   * Start capturing microphone sound levels and emit `soundLevel` events at the chosen interval.
   * A call while the meter runs is ignored: stop it first to change the interval.
   */
  start: (options?: SoundStartOptions) => Promise<void>
  /**
   * Stop capturing microphone sound levels and release audio resources.
   */
  stop: () => Promise<void>
  /**
   * Listen for sound level readings while the meter is running.
   */
  addListener: (eventName: 'soundLevel', listenerFunc: (event: SoundLevel) => void) => Promise<PluginListenerHandle>
  /**
   * Remove all listeners and stop capturing sound levels.
   */
  removeAllListeners: () => Promise<void>
}
