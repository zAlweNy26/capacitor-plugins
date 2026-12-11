import type { PermissionState, PluginListenerHandle } from '@capacitor/core'

/**
 * Array of possible SIM states.
 */
export const SimStates = ['UNKNOWN', 'ABSENT', 'PIN_REQUIRED', 'PUK_REQUIRED', 'NETWORK_LOCKED', 'READY', 'NOT_READY', 'PERMANENTLY_DISABLED', 'IO_ERROR', 'RESTRICTED'] as const

export type SimState = (typeof SimStates)[number]

export interface SimData {
  /** The current state of the SIM card. */
  state: SimState
  /** The slot index of the SIM card. */
  slotIndex?: number
  /** The carrier name of the SIM card. */
  carrierName?: string
  /** The MCC/MNC operator code of the SIM card. */
  operatorCode?: string
  /** The ISO country code of the SIM card. */
  countryIso?: string
  /** Whether the SIM card is roaming. */
  roaming?: boolean
  /** The signal level from 0 to 4 of the active data SIM. */
  signalLevel?: number
}

/**
 * Possible network connection types.
 */
export type ConnectionType = 'bluetooth' | 'cellular' | 'ethernet' | 'none' | 'vpn' | 'wifi' | 'wimax' | 'other' | 'unknown'

/**
 * Possible effective connection types, based on the observed network quality.
 */
export type EffectiveConnectionType = 'slow-2g' | '2g' | '3g' | '4g'

/**
 * Possible Wi-Fi standards.
 */
export type WifiStandard = 'legacy' | 'wifi4' | 'wifi5' | 'wifi6' | 'wifi60ghz' | 'wifi7' | 'unknown'

/**
 * Possible Wi-Fi security types.
 */
export type WifiSecurityType
  = | 'open'
    | 'wep'
    | 'psk'
    | 'eap'
    | 'sae'
    | 'owe'
    | 'wapi_psk'
    | 'wapi_cert'
    | 'eap_wpa3_enterprise'
    | 'eap_wpa3_enterprise_192'
    | 'other'

/**
 * Possible cellular generations.
 */
export type CellularGeneration = '2g' | '3g' | '4g' | '5g' | 'unknown'

export interface WifiData {
  /** The SSID of the connected Wi-Fi network. */
  ssid?: string
  /** The BSSID of the connected Wi-Fi network. */
  bssid?: string
  /** The received signal strength in dBm. */
  rssi?: number
  /** The signal level from 0 to 4. */
  signalLevel?: number
  /** The frequency in MHz. */
  frequency?: number
  /** The link speed in Mbps. */
  linkSpeed?: number
  /** The Wi-Fi standard of the connection. */
  standard?: WifiStandard
  /** The security type of the connection. */
  securityType?: WifiSecurityType
  /** Whether the network is hidden. */
  hidden?: boolean
}

export interface CellularData {
  /** The signal level from 0 to 4. */
  signalLevel?: number
  /** The signal strength in dBm. */
  signalDbm?: number
  /** The radio generation of the data connection. */
  generation?: CellularGeneration
  /** The name of the serving network operator. */
  operatorName?: string
  /** The MCC/MNC code of the serving network operator. */
  operatorCode?: string
  /** The ISO country code of the serving network. */
  countryIso?: string
}

export interface LinkData {
  /** The IP addresses assigned to the active network. */
  ipAddresses?: Array<string>
  /** The name of the network interface. */
  interfaceName?: string
  /** The DNS servers of the active network. */
  dnsServers?: Array<string>
  /** The search domains of the active network. */
  domains?: Array<string>
  /** The maximum transmission unit in bytes. */
  mtu?: number
  /** The HTTP proxy in host:port form. */
  proxy?: string
}

export interface TrafficData {
  /** The total bytes received since boot. */
  rxBytes?: number
  /** The total bytes transmitted since boot. */
  txBytes?: number
  /** The mobile bytes received since boot. */
  mobileRxBytes?: number
  /** The mobile bytes transmitted since boot. */
  mobileTxBytes?: number
}

export interface NetworkData {
  /** Whether the device has a validated internet connection. */
  online: boolean
  /** The reported network connection type. */
  type: ConnectionType
  /** The estimated effective connection type (web only). */
  effectiveType?: EffectiveConnectionType
  /** The estimated downstream bandwidth in Mbps. */
  downlink?: number
  /** The estimated maximum downlink bandwidth in Mbps (web only). */
  downlinkMax?: number
  /** The estimated upstream bandwidth in Mbps. */
  upstream?: number
  /** The estimated round-trip time in milliseconds (web only). */
  rtt?: number
  /** Whether the user has requested reduced data usage. */
  saveData?: boolean
  /** Whether the connection was validated by the system. */
  validated?: boolean
  /** Whether the connection is metered. */
  metered?: boolean
  /** Whether the connection is roaming. */
  roaming?: boolean
  /** Whether airplane mode is enabled. */
  airplaneMode?: boolean
  /** Whether the network is behind a captive portal. */
  captivePortal?: boolean
  /** Wi-Fi specific information, when connected over Wi-Fi. */
  wifi?: WifiData
  /** Cellular specific information, when available. */
  cellular?: CellularData
  /** Link level information of the active network. */
  link?: LinkData
  /** Traffic counters since boot. */
  traffic?: TrafficData
}

export interface ConnectionData {
  /** SIM card information. Empty on platforms without SIM access. */
  sims: Array<SimData>
  /** Network connection information. */
  network?: NetworkData
}

export interface PermissionStatus {
  connection: PermissionState
}

/** Represents the ConnectionPlugin interface. */
export interface ConnectionPlugin {
  /**
   * Returns a Promise that resolves with an object containing connection information.
   * @returns ConnectionData
   */
  getInfos: () => Promise<ConnectionData>
  /**
   * Starts monitoring for connection changes.
   * @returns A Promise that resolves when monitoring has started.
   */
  start: () => Promise<void>
  /**
   * Stops monitoring for connection changes.
   * @returns A Promise that resolves when monitoring has stopped.
   */
  stop: () => Promise<void>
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
  addListener: (eventName: 'connectionChange', listenerFunc: (event: ConnectionData) => void) => Promise<PluginListenerHandle>
  /**
   * Removes all listeners for the connection plugin.
   * @returns A Promise that resolves when all listeners have been removed.
   */
  removeAllListeners: () => Promise<void>
}
