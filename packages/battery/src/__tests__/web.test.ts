import { afterEach, describe, expect, it, vi } from 'vitest'

import { BatteryWeb } from '../web'

class FakeBattery extends EventTarget {
  level = 0.5
  charging = false
  chargingTime = 0
  dischargingTime = 0
}

describe('battery web', () => {
  let battery: FakeBattery

  function useBattery(): BatteryWeb {
    battery = new FakeBattery()
    vi.stubGlobal('navigator', {
      getBattery: vi.fn().mockResolvedValue(battery),
    })
    return new BatteryWeb()
  }

  afterEach(() => {
    vi.unstubAllGlobals()
  })

  it('throws when the Battery Status API is unavailable', async () => {
    vi.stubGlobal('navigator', {})
    const plugin = new BatteryWeb()

    await expect(plugin.getInfos()).rejects.toThrow('Battery Status API is not available')
    await expect(plugin.start()).rejects.toThrow('Battery Status API is not available')
  })

  it('converts Battery Status API values to the plugin contract', async () => {
    const plugin = useBattery()
    battery.level = 0.876
    battery.charging = true
    battery.chargingTime = 3600
    battery.dischargingTime = Number.POSITIVE_INFINITY

    const listener = vi.fn()
    await plugin.addListener('batteryChange', listener)
    await plugin.start()

    expect(listener).toHaveBeenCalledWith({
      level: 88,
      isCharging: true,
      chargingTime: 60,
      dischargingTime: 0,
      status: 'CHARGING',
    })
  })

  it('clamps non-finite levels to zero', async () => {
    const plugin = useBattery()
    battery.level = Number.NaN

    const listener = vi.fn()
    await plugin.addListener('batteryChange', listener)
    await plugin.start()

    expect(listener).toHaveBeenCalledWith(expect.objectContaining({ level: 0 }))
  })

  it('derives the FULL and DISCHARGING statuses', async () => {
    const plugin = useBattery()
    battery.level = 1
    battery.charging = true

    const listener = vi.fn()
    await plugin.addListener('batteryChange', listener)
    await plugin.start()

    expect(listener).toHaveBeenCalledWith(expect.objectContaining({ status: 'FULL' }))

    await plugin.stop()
    battery.charging = false
    await plugin.start()

    expect(listener).toHaveBeenLastCalledWith(expect.objectContaining({ status: 'DISCHARGING' }))
  })

  it('returns approximate battery information', async () => {
    const plugin = useBattery()
    battery.charging = false

    await expect(plugin.getInfos()).resolves.toEqual({
      totalCapacity: 0,
      technology: 'Unknown',
      hasBattery: true,
    })
  })

  it('may report no battery while charging at full level', async () => {
    const plugin = useBattery()
    battery.charging = true
    battery.level = 1

    await expect(plugin.getInfos()).resolves.toEqual({
      totalCapacity: 0,
      technology: 'Unknown',
      hasBattery: false,
    })
  })

  it('notifies listeners when the battery changes', async () => {
    const plugin = useBattery()
    const listener = vi.fn()
    await plugin.addListener('batteryChange', listener)
    await plugin.start()
    listener.mockClear()

    battery.level = 0.25
    battery.dispatchEvent(new Event('levelchange'))

    expect(listener).toHaveBeenCalledWith(expect.objectContaining({ level: 25 }))
  })

  it('does not duplicate listeners when started twice', async () => {
    const plugin = useBattery()
    const listener = vi.fn()
    await plugin.addListener('batteryChange', listener)
    await plugin.start()
    await plugin.start()
    listener.mockClear()

    battery.dispatchEvent(new Event('levelchange'))

    expect(listener).toHaveBeenCalledTimes(1)
  })

  it('removes battery listeners on stop even without AbortSignal support', async () => {
    const plugin = useBattery()
    const removeEventListener = vi.spyOn(battery, 'removeEventListener')
    await plugin.start()
    await plugin.stop()

    for (const event of ['chargingchange', 'chargingtimechange', 'dischargingtimechange', 'levelchange'])
      expect(removeEventListener).toHaveBeenCalledWith(event, expect.any(Function))
  })

  it('stops notifying listeners after stop', async () => {
    const plugin = useBattery()
    const listener = vi.fn()
    await plugin.addListener('batteryChange', listener)
    await plugin.start()
    await plugin.stop()
    listener.mockClear()

    battery.dispatchEvent(new Event('levelchange'))
    expect(listener).not.toHaveBeenCalled()
  })

  it('stops notifying listeners when all listeners are removed', async () => {
    const plugin = useBattery()
    const listener = vi.fn()
    await plugin.addListener('batteryChange', listener)
    await plugin.start()
    await plugin.removeAllListeners()
    listener.mockClear()

    battery.dispatchEvent(new Event('levelchange'))
    expect(listener).not.toHaveBeenCalled()
  })
})
