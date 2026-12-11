import type { PluginListenerHandle } from '@capacitor/core'
import type { ConnectionListenerResult, ConnectionPlugin, ConnectionType, EffectiveConnectionType, NetworkData, PermissionStatus } from './definitions'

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

const getNavigator = (): NavigatorLike | undefined => (globalThis as unknown as { navigator?: NavigatorLike }).navigator

const getEventTarget = (): EventTargetLike => globalThis as unknown as EventTargetLike

export class ConnectionWeb extends WebPlugin implements ConnectionPlugin {
  private listening = false

  private readonly handleChange = (): void => {
    this.notifyListeners('connectionChange', this.getInfosSync())
  }

  async getInfos(): Promise<ConnectionListenerResult> {
    return this.getInfosSync()
  }

  async checkPermissions(): Promise<PermissionStatus> {
    return { connectionAboveOreo: 'granted', connectionUnderOreo: 'granted' }
  }

  async requestPermissions(): Promise<PermissionStatus> {
    return this.checkPermissions()
  }

  async addListener(eventName: string, listenerFunc: (event: ConnectionListenerResult) => void): Promise<PluginListenerHandle> {
    const handle = await super.addListener(eventName, listenerFunc)
    this.startListening()
    return handle
  }

  async removeAllListeners(): Promise<void> {
    await super.removeAllListeners()
    this.stopListening()
  }

  private getInfosSync(): ConnectionListenerResult {
    const navigator = getNavigator()
    const connection = navigator?.connection

    const network: NetworkData = {
      online: navigator?.onLine === true,
      type: connection?.type ?? 'unknown',
      ...(connection?.effectiveType === undefined ? {} : { effectiveType: connection.effectiveType }),
      ...(connection?.downlink === undefined ? {} : { downlink: connection.downlink }),
      ...(connection?.downlinkMax === undefined || !Number.isFinite(connection.downlinkMax) || connection.downlinkMax <= 0
        ? {}
        : { downlinkMax: connection.downlinkMax }),
      ...(connection?.rtt === undefined ? {} : { rtt: connection.rtt }),
      ...(connection?.saveData === undefined ? {} : { saveData: connection.saveData }),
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
