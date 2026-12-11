import { afterEach, describe, expect, it, vi } from 'vitest'

import { ConnectionWeb } from '../web'

describe('connection web', () => {
  afterEach(() => {
    vi.unstubAllGlobals()
  })

  it('reports network information from the browser', async () => {
    vi.stubGlobal('navigator', {
      onLine: true,
      connection: {
        type: 'wifi',
        effectiveType: '4g',
        downlink: 10,
        downlinkMax: 100,
        rtt: 50,
        saveData: false,
      },
    })

    const plugin = new ConnectionWeb()

    await expect(plugin.getInfos()).resolves.toEqual({
      sims: [],
      network: {
        online: true,
        type: 'wifi',
        effectiveType: '4g',
        downlink: 10,
        downlinkMax: 100,
        rtt: 50,
        saveData: false,
      },
    })
  })

  it('ignores non-finite maximum downlink values', async () => {
    vi.stubGlobal('navigator', {
      onLine: true,
      connection: {
        type: 'cellular',
        downlinkMax: Number.POSITIVE_INFINITY,
      },
    })

    const plugin = new ConnectionWeb()

    await expect(plugin.getInfos()).resolves.toEqual({
      sims: [],
      network: {
        online: true,
        type: 'cellular',
      },
    })
  })

  it('falls back to unknown network details', async () => {
    vi.stubGlobal('navigator', { onLine: false })

    const plugin = new ConnectionWeb()

    await expect(plugin.getInfos()).resolves.toEqual({
      sims: [],
      network: {
        online: false,
        type: 'unknown',
      },
    })
  })

  it('reports permissions as granted', async () => {
    const plugin = new ConnectionWeb()

    await expect(plugin.checkPermissions()).resolves.toEqual({
      connectionAboveOreo: 'granted',
      connectionUnderOreo: 'granted',
    })
    await expect(plugin.requestPermissions()).resolves.toEqual({
      connectionAboveOreo: 'granted',
      connectionUnderOreo: 'granted',
    })
  })
})
