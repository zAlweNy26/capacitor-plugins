import type { PermissionState, PluginListenerHandle } from '@capacitor/core'

/**
 * Array of possible SIM states.
 */
export const SimStates = ['UNKNOWN', 'ABSENT', 'PIN_REQUIRED', 'PUK_REQUIRED', 'NETWORK_LOCKED', 'READY', 'NOT_READY', 'PERMANENTLY_DISABLED', 'IO_ERROR', 'RESTRICTED'] as const

export type SimState = (typeof SimStates)[number]

export interface SimData {
  state: SimState
}

/**
 * Possible network connection types.
 */
export type ConnectionType = 'bluetooth' | 'cellular' | 'ethernet' | 'none' | 'wifi' | 'wimax' | 'other' | 'unknown'

/**
 * Possible effective connection types, based on the observed network quality.
 */
export type EffectiveConnectionType = 'slow-2g' | '2g' | '3g' | '4g'

export interface NetworkData {
  /** Whether the browser reports a network connection. */
  online: boolean
  /** The reported network connection type. */
  type: ConnectionType
  /** The estimated effective connection type. */
  effectiveType?: EffectiveConnectionType
  /** The estimated downstream bandwidth in Mbps. */
  downlink?: number
  /** The estimated round-trip time in milliseconds. */
  rtt?: number
  /** Whether the user has requested reduced data usage. */
  saveData?: boolean
}

export interface ConnectionListenerResult {
  /** SIM card information. Empty on platforms without SIM access. */
  sims: Array<SimData>
  /** Network connection information. */
  network?: NetworkData
}

export interface PermissionStatus {
  connectionAboveOreo: PermissionState
  connectionUnderOreo: PermissionState
}

/** Represents the ConnectionPlugin interface. */
export interface ConnectionPlugin {
  /**
   * Returns a Promise that resolves with an object containing connection information.
   * @returns ConnectionListenerResult
   */
  getInfos: () => Promise<ConnectionListenerResult>
  /**
   * Checks the permissions for the connection data.
   * @returns A Promise that resolves to the permission status.
   */
  checkPermissions: () => Promise<PermissionStatus>
  /**
   * Requests permission for the connection data.
   * @returns A Promise that resolves to the permission status.
   */
  requestPermissions: () => Promise<PermissionStatus>
  /**
   * Adds a listener for the given connection event.
   * @param eventName The name of the event to listen for.
   * @param listenerFunc The function to call when the event is triggered.
   * @returns A Promise that resolves to a handle for the listener.
   */
  addListener: (eventName: 'connectionChange', listenerFunc: (event: ConnectionListenerResult) => void) => Promise<PluginListenerHandle>
  /**
   * Removes all listeners for the connection plugin.
   * @returns A Promise that resolves when all listeners have been removed.
   */
  removeAllListeners: () => Promise<void>
}
