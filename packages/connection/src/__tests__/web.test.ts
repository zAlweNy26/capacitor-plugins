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
        metered: false,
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
        metered: true,
      },
    })
  })

  it('omits invalid network metrics', async () => {
    vi.stubGlobal('navigator', {
      onLine: true,
      connection: {
        type: 'wifi',
        downlink: Number.NaN,
        downlinkMax: -1,
        rtt: Number.POSITIVE_INFINITY,
      },
    })

    const plugin = new ConnectionWeb()

    await expect(plugin.getInfos()).resolves.toEqual({
      sims: [],
      network: {
        online: true,
        type: 'wifi',
        metered: false,
      },
    })
  })

  it('normalizes unknown connection types', async () => {
    vi.stubGlobal('navigator', {
      onLine: true,
      connection: {
        type: 'satellite',
        effectiveType: '5g',
      },
    })

    const plugin = new ConnectionWeb()

    await expect(plugin.getInfos()).resolves.toEqual({
      sims: [],
      network: {
        online: true,
        type: 'unknown',
      },
    })
  })

  it('falls back to none when offline', async () => {
    vi.stubGlobal('navigator', { onLine: false })

    const plugin = new ConnectionWeb()

    await expect(plugin.getInfos()).resolves.toEqual({
      sims: [],
      network: {
        online: false,
        type: 'none',
      },
    })
  })

  it('falls back to unknown without a navigator', async () => {
    vi.stubGlobal('navigator', undefined)

    const plugin = new ConnectionWeb()

    await expect(plugin.getInfos()).resolves.toEqual({
      sims: [],
      network: {
        online: false,
        type: 'unknown',
      },
    })
  })

  it('derives metered connections from saveData and network type', async () => {
    vi.stubGlobal('navigator', {
      onLine: true,
      connection: {
        type: 'wifi',
        saveData: true,
      },
    })

    const plugin = new ConnectionWeb()

    await expect(plugin.getInfos()).resolves.toEqual({
      sims: [],
      network: {
        online: true,
        type: 'wifi',
        saveData: true,
        metered: true,
      },
    })
  })

  it('starts and stops listening for network changes', async () => {
    const addEventListener = vi.fn()
    const removeEventListener = vi.fn()
    const connectionAddEventListener = vi.fn()
    const connectionRemoveEventListener = vi.fn()

    vi.stubGlobal('addEventListener', addEventListener)
    vi.stubGlobal('removeEventListener', removeEventListener)
    vi.stubGlobal('navigator', {
      onLine: true,
      connection: {
        addEventListener: connectionAddEventListener,
        removeEventListener: connectionRemoveEventListener,
      },
    })

    const plugin = new ConnectionWeb()

    await plugin.start()

    expect(addEventListener).toHaveBeenCalledWith('online', expect.any(Function))
    expect(addEventListener).toHaveBeenCalledWith('offline', expect.any(Function))
    expect(connectionAddEventListener).toHaveBeenCalledWith('change', expect.any(Function))

    await plugin.stop()

    expect(removeEventListener).toHaveBeenCalledWith('online', expect.any(Function))
    expect(removeEventListener).toHaveBeenCalledWith('offline', expect.any(Function))
    expect(connectionRemoveEventListener).toHaveBeenCalledWith('change', expect.any(Function))
  })

  it('does not register duplicate listeners when started twice', async () => {
    const addEventListener = vi.fn()
    vi.stubGlobal('addEventListener', addEventListener)
    vi.stubGlobal('navigator', { onLine: true })

    const plugin = new ConnectionWeb()
    await plugin.start()
    await plugin.start()

    expect(addEventListener).toHaveBeenCalledTimes(2)
  })

  it('stops network monitoring when all listeners are removed', async () => {
    const removeEventListener = vi.fn()
    vi.stubGlobal('removeEventListener', removeEventListener)
    vi.stubGlobal('navigator', { onLine: true })

    const plugin = new ConnectionWeb()
    await plugin.start()
    await plugin.removeAllListeners()

    expect(removeEventListener).toHaveBeenCalledWith('online', expect.any(Function))
    expect(removeEventListener).toHaveBeenCalledWith('offline', expect.any(Function))
  })

  it('reports permissions as granted', async () => {
    const plugin = new ConnectionWeb()

    await expect(plugin.checkPermissions()).resolves.toEqual({
      connection: 'granted',
    })
    await expect(plugin.requestPermissions()).resolves.toEqual({
      connection: 'granted',
    })
  })
})
