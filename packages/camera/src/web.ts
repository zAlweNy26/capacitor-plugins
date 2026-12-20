import type { CameraInfoPlugin, CameraInfoResult, TorchOptions } from './definitions'

import { WebPlugin } from '@capacitor/core'

interface MediaDeviceLike {
  deviceId?: string
  kind?: string
}

interface NavigatorLike {
  mediaDevices?: {
    enumerateDevices?: () => Promise<MediaDeviceLike[]>
  }
}

function getNavigator(): NavigatorLike | undefined {
  return (globalThis as unknown as { navigator?: NavigatorLike }).navigator
}

export class CameraInfoWeb extends WebPlugin implements CameraInfoPlugin {
  async getInfos(): Promise<CameraInfoResult> {
    const navigator = getNavigator()
    if (!navigator?.mediaDevices?.enumerateDevices) return { cameras: [] }

    try {
      const devices = await navigator.mediaDevices.enumerateDevices()
      const cameras = devices
        .filter(device => device.kind === 'videoinput')
        .map((device, index) => ({
          id: device.deviceId || `camera-${index}`,
          facing: 'unknown' as const,
        }))

      return { cameras }
    }
    catch {
      return { cameras: [] }
    }
  }

  async setTorch(_options: TorchOptions): Promise<void> {
    throw this.unimplemented('setTorch is only available on Android and iOS.')
  }
}
