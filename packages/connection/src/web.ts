import type { PluginListenerHandle } from '@capacitor/core'
import type { ConnectionData, ConnectionPlugin, ConnectionType, EffectiveConnectionType, NetworkData, PermissionStatus } from './definitions'

import { WebPlugin } from '@capacitor/core'

interface NetworkInformationLike {
  type?: ConnectionType
  effectiveType?: EffectiveConnectionType
  downlink?: number
  downlinkMax?: number
  rtt?: number
  saveData?: boolean
  addEventListener?: (type: 'change', listener: () => void) => void
  removeEventListener?: (type: 'change', listener: () => void) => void
}

interface NavigatorLike {
  onLine?: boolean
  connection?: NetworkInformationLike
}

interface EventTargetLike {
  addEventListener?: (type: string, listener: () => void) => void
  removeEventListener?: (type: string, listener: () => void) => void
}

const connectionTypes = new Set<ConnectionType>(['bluetooth', 'wifi', 'ethernet', 'cellular', 'none', 'vpn', 'wimax', 'other', 'unknown'])
const effectiveConnectionTypes = new Set<EffectiveConnectionType>(['slow-2g', '2g', '3g', '4g'])

const getNavigator = (): NavigatorLike | undefined => (globalThis as unknown as { navigator?: NavigatorLike }).navigator

const getEventTarget = (): EventTargetLike => globalThis as unknown as EventTargetLike

function finiteNonNegative(value: number | undefined): number | undefined {
  return value !== undefined && Number.isFinite(value) && value >= 0 ? value : undefined
}

function finitePositive(value: number | undefined): number | undefined {
  return value !== undefined && Number.isFinite(value) && value > 0 ? value : undefined
}

export class ConnectionWeb extends WebPlugin implements ConnectionPlugin {
  private listening = false

  private readonly handleChange = (): void => {
    this.notifyListeners('connectionChange', this.getInfosSync())
  }

  async getInfos(): Promise<ConnectionData> {
    return this.getInfosSync()
  }

  async start(): Promise<void> {
    this.startListening()
  }

  async stop(): Promise<void> {
    this.stopListening()
  }

  async checkPermissions(): Promise<PermissionStatus> {
    return { connection: 'granted' }
  }

  async requestPermissions(): Promise<PermissionStatus> {
    return this.checkPermissions()
  }

  async addListener(eventName: string, listenerFunc: (event: ConnectionData) => void): Promise<PluginListenerHandle> {
    return super.addListener(eventName, listenerFunc)
  }

  async removeAllListeners(): Promise<void> {
    await super.removeAllListeners()
    this.stopListening()
  }

  private getInfosSync(): ConnectionData {
    const navigator = getNavigator()
    const connection = navigator?.connection
    const online = navigator?.onLine === true
    const reportedType = connection?.type !== undefined && connectionTypes.has(connection.type) ? connection.type : undefined
    const type: ConnectionType = !navigator ? 'unknown' : online ? (reportedType ?? 'unknown') : 'none'
    const effectiveType = connection?.effectiveType !== undefined && effectiveConnectionTypes.has(connection.effectiveType)
      ? connection.effectiveType
      : undefined
    const downlink = finiteNonNegative(connection?.downlink)
    const downlinkMax = finitePositive(connection?.downlinkMax)
    const rtt = finiteNonNegative(connection?.rtt)
    const saveData = typeof connection?.saveData === 'boolean' ? connection.saveData : undefined
    const metered = saveData === true || type === 'cellular'
    const hasMeteredSignal = saveData !== undefined || (reportedType !== undefined && reportedType !== 'unknown')

    const network: NetworkData = {
      online,
      type,
      ...(effectiveType === undefined ? {} : { effectiveType }),
      ...(downlink === undefined ? {} : { downlink }),
      ...(downlinkMax === undefined ? {} : { downlinkMax }),
      ...(rtt === undefined ? {} : { rtt }),
      ...(saveData === undefined ? {} : { saveData }),
      ...(hasMeteredSignal ? { metered } : {}),
    }

    return { sims: [], network }
  }

  private startListening(): void {
    if (this.listening) return
    this.listening = true

    const target = getEventTarget()
    target.addEventListener?.('online', this.handleChange)
    target.addEventListener?.('offline', this.handleChange)
    getNavigator()?.connection?.addEventListener?.('change', this.handleChange)
  }

  private stopListening(): void {
    if (!this.listening) return
    this.listening = false

    const target = getEventTarget()
    target.removeEventListener?.('online', this.handleChange)
    target.removeEventListener?.('offline', this.handleChange)
    getNavigator()?.connection?.removeEventListener?.('change', this.handleChange)
  }
}
