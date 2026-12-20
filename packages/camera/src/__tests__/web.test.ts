import { afterEach, describe, expect, it, vi } from 'vitest'
import { CameraInfoWeb } from '../web'

describe('cameraInfoWeb', () => {
  afterEach(() => {
    vi.unstubAllGlobals()
  })

  it('returns an empty list when media devices are unavailable', async () => {
    vi.stubGlobal('navigator', {})
    const plugin = new CameraInfoWeb()

    await expect(plugin.getInfos()).resolves.toEqual({ cameras: [] })
  })

  it('returns video input devices with unknown facing and no resolutions', async () => {
    vi.stubGlobal('navigator', {
      mediaDevices: {
        enumerateDevices: vi.fn().mockResolvedValue([
          { deviceId: 'rear', kind: 'videoinput' },
          { deviceId: 'mic', kind: 'audioinput' },
          { deviceId: '', kind: 'videoinput' },
        ]),
      },
    })
    const plugin = new CameraInfoWeb()

    await expect(plugin.getInfos()).resolves.toEqual({
      cameras: [
        { id: 'rear', facing: 'unknown' },
        { id: 'camera-1', facing: 'unknown' },
      ],
    })
  })

  it('returns an empty list when enumeration fails', async () => {
    vi.stubGlobal('navigator', {
      mediaDevices: {
        enumerateDevices: vi.fn().mockRejectedValue(new Error('denied')),
      },
    })
    const plugin = new CameraInfoWeb()

    await expect(plugin.getInfos()).resolves.toEqual({ cameras: [] })
  })

  it('rejects the torch, which browsers cannot switch on', async () => {
    const plugin = new CameraInfoWeb()

    await expect(plugin.setTorch({ id: 'rear', enabled: true })).rejects.toMatchObject({ code: 'UNIMPLEMENTED' })
  })
})
