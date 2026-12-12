import type { Features, RuntimeInfo, SystemInfoPlugin, SystemInformation } from './definitions'

import { WebPlugin } from '@capacitor/core'
import platform from 'platform'

interface UserAgentDataValues {
  architecture?: string
  bitness?: string
  model?: string
  platform?: string
  platformVersion?: string
}

interface UserAgentDataLike {
  getHighEntropyValues?: (hints: string[]) => Promise<UserAgentDataValues>
}

interface MediaDeviceLike {
  kind?: string
}

interface NavigatorLike {
  bluetooth?: unknown
  connection?: {
    type?: string
  }
  deviceMemory?: number
  geolocation?: unknown
  getGamepads?: unknown
  hardwareConcurrency?: number
  language?: string
  languages?: readonly string[]
  maxTouchPoints?: number
  mediaDevices?: {
    enumerateDevices?: () => Promise<MediaDeviceLike[]>
  }
  storage?: {
    estimate?: () => Promise<{ quota?: number, usage?: number }>
  }
  userAgentData?: UserAgentDataLike
}

interface PerformanceLike {
  memory?: {
    usedJSHeapSize?: number
  }
}

interface StorageEstimate {
  quota: number
  usage: number
}

const androidVersionToApi = new Map<string, number>([
  ['7.0', 24],
  ['7.1', 25],
  ['8.0', 26],
  ['8.1', 27],
  ['9', 28],
  ['10', 29],
  ['11', 30],
  ['12', 31],
  ['12.1', 32],
  ['13', 33],
  ['14', 34],
  ['15', 35],
  ['16', 36],
])

const androidApiToCodename = new Map<number, string>([
  [36, 'Baklava'],
  [35, 'Vanilla Ice Cream'],
  [34, 'Upside Down Cake'],
  [33, 'Tiramisu'],
  [32, 'Snow Cone'],
  [31, 'Snow Cone'],
  [30, 'Red Velvet Cake'],
  [29, 'Quince Tart'],
  [28, 'Pie'],
  [27, 'Oreo'],
  [26, 'Oreo'],
  [25, 'Nougat'],
  [24, 'Nougat'],
])

function getNavigator(): NavigatorLike | undefined {
  return (globalThis as unknown as { navigator?: NavigatorLike }).navigator
}

function getPerformance(): PerformanceLike | undefined {
  return (globalThis as unknown as { performance?: PerformanceLike }).performance
}

async function getStorageEstimate(): Promise<StorageEstimate> {
  try {
    const estimate = await getNavigator()?.storage?.estimate?.()
    const quota = estimate?.quota
    const usage = estimate?.usage
    return {
      quota: typeof quota === 'number' && Number.isFinite(quota) && quota >= 0 ? quota : 0,
      usage: typeof usage === 'number' && Number.isFinite(usage) && usage >= 0 ? usage : 0,
    }
  }
  catch {
    return { quota: 0, usage: 0 }
  }
}

async function getUserAgentData(): Promise<UserAgentDataValues | undefined> {
  try {
    return await getNavigator()?.userAgentData?.getHighEntropyValues?.([
      'architecture',
      'bitness',
      'model',
      'platform',
      'platformVersion',
    ])
  }
  catch {
    return undefined
  }
}

function parseAndroidSdk(version: string | undefined): number | undefined {
  if (!version) return undefined

  const parts = version.split('.')
  const major = parts[0]
  const minor = parts[1]
  return androidVersionToApi.get(minor ? `${major}.${minor}` : major) ?? androidVersionToApi.get(major)
}

function getSupportedAbis(data: UserAgentDataValues | undefined): string[] | undefined {
  if (!data?.architecture) return undefined

  const bitness = data.bitness
  if (data.architecture === 'arm') {
    if (bitness === '64') return ['arm64-v8a']
    if (bitness === '32') return ['armeabi-v7a']
    return ['arm64-v8a', 'armeabi-v7a']
  }
  if (data.architecture === 'x86') {
    if (bitness === '64') return ['x86_64']
    if (bitness === '32') return ['x86']
    return ['x86_64', 'x86']
  }

  return [data.architecture]
}

export class SystemInfoWeb extends WebPlugin implements SystemInfoPlugin {
  private runtimeTimer: ReturnType<typeof setInterval> | undefined
  private runtimePending = false

  async getInfos(): Promise<SystemInformation> {
    const navigator = getNavigator()
    const userAgentData = await getUserAgentData()
    const features = new Set<Features>()

    if ('NDEFReader' in globalThis)
      features.add('nfc')
    if (navigator?.bluetooth) {
      features.add('bluetooth')
      features.add('bluetoothLowEnergy')
    }
    if (navigator?.geolocation)
      features.add('gps')
    if ((navigator?.maxTouchPoints ?? 0) > 0)
      features.add('touchscreen')
    if (typeof navigator?.getGamepads === 'function')
      features.add('gamepad')
    if (navigator?.connection?.type === 'wifi')
      features.add('wifi')
    if (navigator?.connection?.type === 'ethernet')
      features.add('ethernet')

    if (navigator?.mediaDevices?.enumerateDevices) {
      try {
        const devices = await navigator.mediaDevices.enumerateDevices()
        if (devices.some(device => device.kind === 'videoinput'))
          features.add('camera')
        if (devices.some(device => device.kind === 'audiooutput'))
          features.add('speaker')
        if (devices.some(device => device.kind === 'audioinput'))
          features.add('microphone')
      }
      catch {}
    }

    const storage = await getStorageEstimate()
    const deviceMemory = navigator?.deviceMemory
    const hardwareConcurrency = navigator?.hardwareConcurrency
    const osName = userAgentData?.platform || platform.os?.family || 'Unknown'
    const osVersion = userAgentData?.platformVersion || platform.os?.version || 'Unknown'
    const sdkVersion = osName === 'Android' ? parseAndroidSdk(userAgentData?.platformVersion) : undefined
    const sdkName = sdkVersion ? androidApiToCodename.get(sdkVersion) ?? 'Unknown' : undefined
    const supportedABIs = osName === 'Android' ? getSupportedAbis(userAgentData) : undefined
    const locales = navigator?.languages?.length
      ? [...navigator.languages]
      : navigator?.language
        ? [navigator.language]
        : ['Unknown']

    return {
      osName,
      osVersion,
      brandName: platform.product || 'Unknown',
      manufacturer: platform.manufacturer || 'Unknown',
      ...(sdkVersion !== undefined ? { sdkVersion } : {}),
      ...(sdkName !== undefined ? { sdkName } : {}),
      ...(userAgentData?.model ? { modelID: userAgentData.model } : {}),
      ...(supportedABIs ? { supportedABIs } : {}),
      locales,
      timezone: new Intl.DateTimeFormat().resolvedOptions().timeZone || 'Unknown',
      totalRAM: typeof deviceMemory === 'number' && Number.isFinite(deviceMemory) && deviceMemory > 0 ? deviceMemory * 1024 ** 3 : 0,
      totalHDD: storage.quota,
      totalCores: typeof hardwareConcurrency === 'number' && Number.isFinite(hardwareConcurrency) && hardwareConcurrency > 0 ? Math.floor(hardwareConcurrency) : 1,
      features: [...features],
    }
  }

  async start(): Promise<void> {
    if (this.runtimeTimer) return

    await this.emitRuntimeInfo()
    this.runtimeTimer = setInterval(() => {
      void this.emitRuntimeInfo()
    }, 1000)
  }

  async stop(): Promise<void> {
    if (this.runtimeTimer) {
      clearInterval(this.runtimeTimer)
      this.runtimeTimer = undefined
    }
  }

  async removeAllListeners(): Promise<void> {
    await this.stop()
    return super.removeAllListeners()
  }

  private async getRuntimeInfo(): Promise<RuntimeInfo> {
    const storage = await getStorageEstimate()
    const usedRAM = getPerformance()?.memory?.usedJSHeapSize

    return {
      usedRAM: typeof usedRAM === 'number' && Number.isFinite(usedRAM) && usedRAM >= 0 ? usedRAM : 0,
      usedHDD: storage.usage,
      usedSD: 0,
    }
  }

  private async emitRuntimeInfo(): Promise<void> {
    if (this.runtimePending) return

    this.runtimePending = true
    try {
      await this.notifyListeners('runtimeChange', await this.getRuntimeInfo(), true)
    }
    finally {
      this.runtimePending = false
    }
  }
}
