import type { BatteryData, BatteryInfo, BatteryPlugin } from './definitions'

import { WebPlugin } from '@capacitor/core'

const batteryEvents = ['chargingchange', 'chargingtimechange', 'dischargingtimechange', 'levelchange'] as const

function secondsToMinutes(value: number): number {
  if (!Number.isFinite(value) || value < 0) return 0
  return Math.round(value / 60)
}

export class BatteryWeb extends WebPlugin implements BatteryPlugin {
  private battery!: BatteryManager
  private abortController?: AbortController
  private started = false

  private readonly handleBatteryChange = (): void => {
    this.getBatteryData()
  }

  private async checkBatteryApi(): Promise<void> {
    if (typeof navigator === 'undefined' || !('getBattery' in navigator))
      throw this.unavailable('Battery Status API is not available in this browser.')

    this.battery = await navigator.getBattery()
  }

  private getBatteryData(notify = true): BatteryData {
    const rawLevel = Number.isFinite(this.battery.level) ? this.battery.level : 0
    const level = Math.min(100, Math.max(0, Math.round(rawLevel * 100)))
    const isCharging = this.battery.charging
    const status: BatteryData['status'] = isCharging
      ? (level >= 100 ? 'FULL' : 'CHARGING')
      : 'DISCHARGING'

    const result: BatteryData = {
      level,
      isCharging,
      chargingTime: secondsToMinutes(this.battery.chargingTime),
      dischargingTime: secondsToMinutes(this.battery.dischargingTime),
      status,
    }

    if (notify) this.notifyListeners('batteryChange', result)

    return result
  }

  async getInfos(): Promise<BatteryInfo> {
    await this.checkBatteryApi()

    return {
      totalCapacity: 0,
      technology: 'Unknown',
      hasBattery: !this.battery.charging || this.battery.level < 1,
    }
  }

  async start(): Promise<void> {
    if (this.started) return

    await this.checkBatteryApi()

    this.abortController?.abort('restart')
    this.abortController = new AbortController()
    this.started = true

    for (const event of batteryEvents) {
      this.battery.addEventListener(event, this.handleBatteryChange, {
        signal: this.abortController.signal,
      })
    }

    this.getBatteryData()
  }

  async stop(): Promise<void> {
    if (this.battery) {
      for (const event of batteryEvents)
        this.battery.removeEventListener(event, this.handleBatteryChange)
    }

    this.abortController?.abort('stop')
    this.abortController = undefined
    this.started = false
  }

  async removeAllListeners(): Promise<void> {
    await this.stop()
    return super.removeAllListeners()
  }
}
