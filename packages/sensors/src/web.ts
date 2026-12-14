import type { SensorData, SensorDelay, SensorOptions, SensorPermissionOptions, SensorResult, SensorsPermissionStatus, SensorsPlugin, SensorType } from './definitions'

import { WebPlugin } from '@capacitor/core'
import { SensorTypes } from './definitions'

type GenericSensorConstructor = new (options?: { frequency?: number }) => Sensor

type MotionMapping = 'accelerometer' | 'linear' | 'gravity' | 'gyroscope'
type DerivedMode = 'motion' | 'significant' | 'stationary' | 'step-detector' | 'step-counter'
type OrientationEventName = 'deviceorientation' | 'deviceorientationabsolute'

interface GenericSource {
  kind: 'generic'
  constructorName: string
}

interface MotionSource {
  kind: 'motion'
  mapping: MotionMapping
}

interface OrientationSource {
  kind: 'orientation'
  eventName: OrientationEventName
  requireAbsolute: boolean
}

interface DerivedSource {
  kind: 'derived'
  mode: DerivedMode
}

type SensorSource = GenericSource | MotionSource | OrientationSource | DerivedSource

interface Vector3Like {
  x: number | null
  y: number | null
  z: number | null
}

interface RotationRateLike {
  alpha: number | null
  beta: number | null
  gamma: number | null
}

interface MotionEventLike extends Event {
  acceleration?: Vector3Like | null
  accelerationIncludingGravity?: Vector3Like | null
  rotationRate?: RotationRateLike | null
}

interface OrientationEventLike extends Event {
  alpha?: number | null
  beta?: number | null
  gamma?: number | null
  absolute?: boolean
}

interface EventTargetLike {
  addEventListener?: (type: string, listener: (event: Event) => void, options?: AddEventListenerOptions) => void
  removeEventListener?: (type: string, listener: (event: Event) => void, options?: EventListenerOptions) => void
}

type GlobalLike = Record<string, unknown>

const globalObject = globalThis as unknown as GlobalLike
const getEventTarget = (): EventTargetLike => globalThis as unknown as EventTargetLike

const webSensorFrequency: Record<SensorDelay, number> = {
  FASTEST: 0,
  GAME: 50,
  UI: 16,
  NORMAL: 5,
}

const genericSensorConstructors: Partial<Record<SensorType, string>> = {
  ABSOLUTE_ORIENTATION: 'AbsoluteOrientationSensor',
  ACCELEROMETER: 'Accelerometer',
  AMBIENT_LIGHT: 'AmbientLightSensor',
  GRAVITY: 'GravitySensor',
  GYROSCOPE: 'Gyroscope',
  LINEAR_ACCELERATION: 'LinearAccelerationSensor',
  MAGNETOMETER: 'Magnetometer',
  RELATIVE_ORIENTATION: 'RelativeOrientationSensor',
}

const orientationTypes = new Set<SensorType>([
  'ABSOLUTE_ORIENTATION',
  'RELATIVE_ORIENTATION',
  'ROTATION_VECTOR',
  'GAME_ROTATION_VECTOR',
  'GEOMAGNETIC_ROTATION_VECTOR',
])

const webNeededPerms = {
  ABSOLUTE_ORIENTATION: ['accelerometer', 'gyroscope', 'magnetometer'],
  ACCELEROMETER: ['accelerometer'],
  AMBIENT_LIGHT: ['ambient-light-sensor'],
  GRAVITY: ['accelerometer'],
  GYROSCOPE: ['gyroscope'],
  LINEAR_ACCELERATION: ['accelerometer'],
  MAGNETOMETER: ['magnetometer'],
  MOTION_DETECTOR: ['accelerometer'],
  RELATIVE_ORIENTATION: ['accelerometer', 'gyroscope'],
  ROTATION_VECTOR: ['accelerometer', 'gyroscope'],
  GAME_ROTATION_VECTOR: ['accelerometer', 'gyroscope'],
  GEOMAGNETIC_ROTATION_VECTOR: ['accelerometer', 'magnetometer'],
  SIGNIFICANT_MOTION: ['accelerometer'],
  STATIONARY_DETECTOR: ['accelerometer'],
  STEP_COUNTER: ['accelerometer'],
  STEP_DETECTOR: ['accelerometer'],
  TEMPERATURE: [],
  HEART_BEAT: [],
  HEART_RATE: [],
  POSE_6DOF: [],
  PRESSURE: [],
  PROXIMITY: [],
  RELATIVE_HUMIDITY: [],
} satisfies Record<SensorType, Array<'accelerometer' | 'ambient-light-sensor' | 'gyroscope' | 'magnetometer'>>

function getConstructor(name: string): GenericSensorConstructor | undefined {
  const constructor = globalObject[name]
  return typeof constructor === 'function' ? constructor as GenericSensorConstructor : undefined
}

function getErrorMessage(error: unknown): string {
  return error instanceof Error ? error.message : String(error)
}

function hasDeviceMotion(): boolean {
  return 'ondevicemotion' in globalObject
}

function hasAccelerationSource(): boolean {
  return getConstructor('Accelerometer') !== undefined || hasDeviceMotion()
}

function getMotionSource(mapping: MotionMapping): MotionSource | undefined {
  return hasDeviceMotion() ? { kind: 'motion', mapping } : undefined
}

function getDerivedSource(mode: DerivedMode): DerivedSource | undefined {
  return hasAccelerationSource() ? { kind: 'derived', mode } : undefined
}

function getOrientationSource(requireAbsolute: boolean): OrientationSource | undefined {
  const hasAbsoluteEvent = 'ondeviceorientationabsolute' in globalObject
  const hasRelativeEvent = 'ondeviceorientation' in globalObject

  if (requireAbsolute) {
    if (hasAbsoluteEvent)
      return { kind: 'orientation', eventName: 'deviceorientationabsolute', requireAbsolute: false }
    if (hasRelativeEvent)
      return { kind: 'orientation', eventName: 'deviceorientation', requireAbsolute: true }
    return undefined
  }

  if (hasRelativeEvent)
    return { kind: 'orientation', eventName: 'deviceorientation', requireAbsolute: false }
  if (hasAbsoluteEvent)
    return { kind: 'orientation', eventName: 'deviceorientationabsolute', requireAbsolute: false }
  return undefined
}

function resolveSource(type: SensorType): SensorSource | undefined {
  const constructorName = genericSensorConstructors[type]
  if (constructorName && getConstructor(constructorName))
    return { kind: 'generic', constructorName }

  switch (type) {
    case 'ACCELEROMETER':
      return getMotionSource('accelerometer')
    case 'LINEAR_ACCELERATION':
      return getMotionSource('linear')
    case 'GRAVITY':
      return getMotionSource('gravity')
    case 'GYROSCOPE':
      return getMotionSource('gyroscope')
    case 'MOTION_DETECTOR':
      return getDerivedSource('motion')
    case 'SIGNIFICANT_MOTION':
      return getDerivedSource('significant')
    case 'STATIONARY_DETECTOR':
      return getDerivedSource('stationary')
    case 'STEP_DETECTOR':
      return getDerivedSource('step-detector')
    case 'STEP_COUNTER':
      return getDerivedSource('step-counter')
    case 'ABSOLUTE_ORIENTATION':
      return getOrientationSource(true)
    case 'RELATIVE_ORIENTATION':
      return getOrientationSource(false)
    case 'GAME_ROTATION_VECTOR':
      if (getConstructor('RelativeOrientationSensor'))
        return { kind: 'generic', constructorName: 'RelativeOrientationSensor' }
      return getOrientationSource(false)
    case 'GEOMAGNETIC_ROTATION_VECTOR':
      if (getConstructor('AbsoluteOrientationSensor'))
        return { kind: 'generic', constructorName: 'AbsoluteOrientationSensor' }
      return getOrientationSource(true)
    case 'ROTATION_VECTOR': {
      if (getConstructor('AbsoluteOrientationSensor'))
        return { kind: 'generic', constructorName: 'AbsoluteOrientationSensor' }
      if (getConstructor('RelativeOrientationSensor'))
        return { kind: 'generic', constructorName: 'RelativeOrientationSensor' }
      const absolute = getOrientationSource(true)
      if (absolute?.eventName === 'deviceorientationabsolute') return absolute
      return getOrientationSource(false)
    }
    default:
      return undefined
  }
}

function getVector(vector?: Vector3Like | null): [number, number, number] {
  return [vector?.x ?? 0, vector?.y ?? 0, vector?.z ?? 0]
}

function toRadians(value: number | null | undefined): number {
  return (value ?? 0) * Math.PI / 180
}

function orientationToQuaternion(alpha: number, beta: number, gamma: number): [number, number, number, number] {
  const halfAlpha = toRadians(alpha) / 2
  const halfBeta = toRadians(beta) / 2
  const halfGamma = toRadians(gamma) / 2
  const cosAlpha = Math.cos(halfAlpha)
  const sinAlpha = Math.sin(halfAlpha)
  const cosBeta = Math.cos(halfBeta)
  const sinBeta = Math.sin(halfBeta)
  const cosGamma = Math.cos(halfGamma)
  const sinGamma = Math.sin(halfGamma)

  return [
    sinBeta * cosGamma * cosAlpha - cosBeta * sinGamma * sinAlpha,
    cosBeta * sinGamma * cosAlpha + sinBeta * cosGamma * sinAlpha,
    cosBeta * cosGamma * sinAlpha - sinBeta * sinGamma * cosAlpha,
    cosBeta * cosGamma * cosAlpha + sinBeta * sinGamma * sinAlpha,
  ]
}

function readGenericValues(sensor: Sensor): number[] {
  const reading = sensor as unknown as Record<string, unknown>
  if (typeof reading.illuminance === 'number') return [reading.illuminance]
  if (Array.isArray(reading.quaternion)) return reading.quaternion.map(value => Number(value))

  const values: number[] = []
  if (typeof reading.x === 'number') values.push(reading.x)
  if (typeof reading.y === 'number') values.push(reading.y)
  if (typeof reading.z === 'number') values.push(reading.z)
  return values
}

function toNanoseconds(timestamp: number): number {
  return Math.round(timestamp * 1_000_000)
}

class WebSensor implements SensorData {
  private sensor: Sensor | undefined
  private source: SensorSource | undefined
  private abortController: AbortController | undefined
  private readingHandler: (() => void) | undefined
  private errorHandler: (() => void) | undefined
  private started = false
  private lastEmit = 0
  private gravityEstimate: [number, number, number] = [0, 0, 0]
  private gravityInitialized = false
  private motionActive = false
  private significantStartedAt: number | undefined
  private significantEmitted = false
  private stationarySamples: number[] = []
  private stationaryEmitted = false
  private stepArmed = true
  private stepCount = 0
  private lastStepAt = 0

  constructor(
    public notify: (eventName: SensorType, data: SensorResult) => void,
    public type: SensorType,
    public delay: SensorDelay = 'NORMAL',
  ) {
    this.source = resolveSource(type)
  }

  get present(): boolean {
    return this.source !== undefined
  }

  start(): void {
    if (this.started || !this.source) return
    this.started = true
    this.abortController = new AbortController()

    try {
      if (this.source.kind === 'generic')
        this.startGeneric(this.source.constructorName, sensor => this.emit(readGenericValues(sensor), sensor.timestamp || 0))
      else if (this.source.kind === 'motion')
        this.startMotion()
      else if (this.source.kind === 'orientation')
        this.startOrientation(this.source)
      else
        this.startDerived()
    }
    catch (error) {
      this.stop()
      throw error
    }
  }

  stop(): void {
    this.abortController?.abort('stop')
    this.abortController = undefined

    const target = getEventTarget()
    target.removeEventListener?.('devicemotion', this.handleMotion)
    target.removeEventListener?.('devicemotion', this.handleDerivedMotion)
    target.removeEventListener?.('deviceorientation', this.handleOrientation)
    target.removeEventListener?.('deviceorientationabsolute', this.handleOrientation)

    if (this.sensor && this.readingHandler) {
      this.sensor.removeEventListener('reading', this.readingHandler)
      if (this.errorHandler) this.sensor.removeEventListener('error', this.errorHandler)
      try {
        this.sensor.stop()
      }
      catch {}
    }

    this.sensor = undefined
    this.readingHandler = undefined
    this.errorHandler = undefined
    this.started = false
    this.lastEmit = 0
    this.gravityInitialized = false
    this.motionActive = false
    this.significantStartedAt = undefined
    this.significantEmitted = false
    this.stationarySamples = []
    this.stationaryEmitted = false
    this.stepArmed = true
    this.lastStepAt = 0
  }

  private startGeneric(constructorName: string, onReading: (sensor: Sensor) => void): void {
    const Constructor = getConstructor(constructorName)
    if (!Constructor) throw new Error(`Sensor ${constructorName} is not available in this browser.`)

    let sensor: Sensor
    try {
      sensor = new Constructor({ frequency: webSensorFrequency[this.delay] })
    }
    catch (error) {
      throw new Error(`Sensor ${constructorName} is not available in this browser: ${getErrorMessage(error)}`, { cause: error })
    }

    this.sensor = sensor
    this.readingHandler = () => {
      if (this.started) onReading(sensor)
    }
    this.errorHandler = () => {
      this.stop()
    }
    sensor.addEventListener('reading', this.readingHandler)
    sensor.addEventListener('error', this.errorHandler)

    try {
      sensor.start()
    }
    catch (error) {
      throw new Error(`Sensor ${constructorName} could not be started: ${getErrorMessage(error)}`, { cause: error })
    }
  }

  private startMotion(): void {
    getEventTarget().addEventListener?.('devicemotion', this.handleMotion, {
      signal: this.abortController?.signal,
    })
  }

  private startOrientation(source: OrientationSource): void {
    getEventTarget().addEventListener?.(source.eventName, this.handleOrientation, {
      signal: this.abortController?.signal,
    })
  }

  private startDerived(): void {
    if (getConstructor('Accelerometer')) {
      this.startGeneric('Accelerometer', (sensor) => {
        const reading = sensor as unknown as { x?: number, y?: number, z?: number }
        const x = reading.x ?? 0
        const y = reading.y ?? 0
        const z = reading.z ?? 0
        this.analyzeDerived(Math.hypot(x, y, z), x, y, z, sensor.timestamp || 0)
      })
      return
    }

    getEventTarget().addEventListener?.('devicemotion', this.handleDerivedMotion, {
      signal: this.abortController?.signal,
    })
  }

  private shouldEmit(timestamp: number): boolean {
    const frequency = webSensorFrequency[this.delay]
    const interval = frequency > 0 ? 1000 / frequency : 0
    if (interval === 0 || this.lastEmit === 0 || timestamp - this.lastEmit >= interval) {
      this.lastEmit = timestamp
      return true
    }
    return false
  }

  private readonly handleMotion = (event: Event): void => {
    if (!this.started || this.source?.kind !== 'motion') return
    const motion = event as MotionEventLike
    if (!this.shouldEmit(motion.timeStamp)) return

    const includingGravity = getVector(motion.accelerationIncludingGravity)
    if (!this.gravityInitialized) {
      this.gravityEstimate = includingGravity
      this.gravityInitialized = true
    }
    else
      this.gravityEstimate = this.gravityEstimate.map((value, index) => value * 0.8 + includingGravity[index] * 0.2) as [number, number, number]

    const acceleration = motion.acceleration ? getVector(motion.acceleration) : undefined

    let values: number[]
    if (this.source.mapping === 'accelerometer')
      values = includingGravity

    else if (this.source.mapping === 'linear') {
      values = acceleration
        ?? includingGravity.map((value, index) => value - this.gravityEstimate[index]) as [number, number, number]
    }
    else if (this.source.mapping === 'gravity') {
      values = acceleration
        ? includingGravity.map((value, index) => value - acceleration[index]) as [number, number, number]
        : this.gravityEstimate
    }
    else {
      values = [
        toRadians(motion.rotationRate?.beta),
        toRadians(motion.rotationRate?.gamma),
        toRadians(motion.rotationRate?.alpha),
      ]
    }

    this.emit(values, motion.timeStamp)
  }

  private readonly handleDerivedMotion = (event: Event): void => {
    if (!this.started) return
    const motion = event as MotionEventLike
    const [x, y, z] = getVector(motion.accelerationIncludingGravity)
    this.analyzeDerived(Math.abs(Math.hypot(x, y, z) - 9.80665), x, y, z, motion.timeStamp)
  }

  private readonly handleOrientation = (event: Event): void => {
    if (!this.started || this.source?.kind !== 'orientation') return
    const orientation = event as OrientationEventLike
    if (this.source.requireAbsolute && orientation.absolute !== true) return
    if (orientation.alpha == null && orientation.beta == null && orientation.gamma == null) return
    if (!this.shouldEmit(orientation.timeStamp)) return

    const values = orientationToQuaternion(orientation.alpha ?? 0, orientation.beta ?? 0, orientation.gamma ?? 0)
    this.emit(values, orientation.timeStamp)
  }

  private analyzeDerived(deviation: number, x: number, y: number, z: number, timestamp: number): void {
    if (this.source?.kind !== 'derived') return

    switch (this.source.mode) {
      case 'motion':
        if (deviation > 1.5 && !this.motionActive) {
          this.motionActive = true
          this.emit([x, y, z], timestamp)
        }
        else if (deviation < 0.8)
          this.motionActive = false

        break
      case 'significant':
        if (deviation > 1.2) {
          this.significantStartedAt ??= timestamp
          if (!this.significantEmitted && timestamp - this.significantStartedAt >= 500) {
            this.significantEmitted = true
            this.emit([1], timestamp)
          }
        }
        else {
          this.significantStartedAt = undefined
          this.significantEmitted = false
        }
        break
      case 'stationary': {
        this.stationarySamples.push(deviation)
        if (this.stationarySamples.length > 10) this.stationarySamples.shift()
        if (this.stationarySamples.length === 10) {
          const mean = this.stationarySamples.reduce((sum, value) => sum + value, 0) / this.stationarySamples.length
          const variance = this.stationarySamples.reduce((sum, value) => sum + (value - mean) ** 2, 0) / this.stationarySamples.length
          if (variance < 0.05 && !this.stationaryEmitted) {
            this.stationaryEmitted = true
            this.emit([1], timestamp)
          }
          else if (variance > 0.2)
            this.stationaryEmitted = false
        }
        break
      }
      case 'step-detector':
      case 'step-counter':
        if (deviation > 1.5 && this.stepArmed && timestamp - this.lastStepAt > 250) {
          this.stepArmed = false
          this.lastStepAt = timestamp
          this.stepCount++
          this.emit(this.source.mode === 'step-counter' ? [this.stepCount] : [1], timestamp)
        }
        else if (deviation < 0.8)
          this.stepArmed = true

        break
    }
  }

  private emit(values: number[], timestamp: number): void {
    this.notify(this.type, {
      accuracy: 0,
      timestamp: toNanoseconds(timestamp),
      values,
    })
  }
}

export class SensorsWeb extends WebPlugin implements SensorsPlugin {
  private sensors: WebSensor[] = []

  private onSensorData = (eventName: SensorType, data: SensorResult): void => {
    this.notifyListeners(eventName, data, true)
  }

  async checkPermissions(options?: SensorPermissionOptions): Promise<SensorsPermissionStatus> {
    return { sensors: await this.queryPermissions(options?.type) ?? 'prompt' }
  }

  async requestPermissions(options?: SensorPermissionOptions): Promise<SensorsPermissionStatus> {
    const iosPermission = await this.requestIosPermission(options?.type)
    const permission = await this.queryPermissions(options?.type)

    if (permission === 'denied' || iosPermission === 'denied') return { sensors: 'denied' }
    if (permission === 'granted' || iosPermission === 'granted') return { sensors: 'granted' }
    return { sensors: iosPermission ?? permission ?? 'prompt' }
  }

  async start(options: { type: SensorType }): Promise<void> {
    const sensor = this.sensors.find(item => item.type === options.type)
    if (!sensor) throw this.unavailable(`Sensor of type ${options.type} not initialized.`)
    sensor.start()
  }

  async stop(options: { type: SensorType }): Promise<void> {
    const sensor = this.sensors.find(item => item.type === options.type)
    if (!sensor) throw this.unavailable(`Sensor of type ${options.type} not initialized.`)
    sensor.stop()
  }

  async init(options: SensorOptions): Promise<SensorData | undefined> {
    const { type, delay = 'NORMAL' } = options
    const existing = this.sensors.find(sensor => sensor.type === type)
    if (existing) return { type, delay: existing.delay }

    const sensor = new WebSensor(this.onSensorData, type, delay)
    if (!sensor.present) return undefined

    this.sensors.push(sensor)
    return { type, delay }
  }

  async getAvailableSensors(): Promise<{ sensors: SensorType[] }> {
    return {
      sensors: SensorTypes.filter(type => resolveSource(type) !== undefined),
    }
  }

  async removeAllListeners(): Promise<void> {
    for (const sensor of this.sensors) sensor.stop()
    return super.removeAllListeners()
  }

  private async queryPermissions(type?: SensorType): Promise<'denied' | 'granted' | 'prompt' | undefined> {
    const navigator = (globalThis as unknown as { navigator?: { permissions?: Permissions } }).navigator
    const permissions = navigator?.permissions
    if (!permissions?.query) return undefined

    const names = Array.from(new Set(type ? webNeededPerms[type] : Object.values(webNeededPerms).flat()))
    const results = await Promise.allSettled(
      names.map(name => permissions.query({ name: name as PermissionName })),
    )
    const states = results
      .filter((result): result is PromiseFulfilledResult<PermissionStatus> => result.status === 'fulfilled')
      .map(result => result.value.state)

    if (states.includes('denied')) return 'denied'
    if (states.length > 0 && states.every(state => state === 'granted')) return 'granted'
    return states.length > 0 ? 'prompt' : undefined
  }

  private async requestIosPermission(type?: SensorType): Promise<'denied' | 'granted' | 'prompt' | undefined> {
    const eventNames: Array<'DeviceMotionEvent' | 'DeviceOrientationEvent'> = type
      ? [orientationTypes.has(type) ? 'DeviceOrientationEvent' : 'DeviceMotionEvent']
      : ['DeviceMotionEvent', 'DeviceOrientationEvent']

    let result: 'denied' | 'granted' | 'prompt' | undefined
    for (const eventName of eventNames) {
      const eventConstructor = globalObject[eventName] as { requestPermission?: () => Promise<string> } | undefined
      if (typeof eventConstructor?.requestPermission !== 'function') continue

      try {
        const state = await eventConstructor.requestPermission()
        if (state === 'denied') return 'denied'
        result = state === 'granted' ? 'granted' : 'prompt'
      }
      catch {
        result = 'prompt'
      }
    }

    return result
  }
}
