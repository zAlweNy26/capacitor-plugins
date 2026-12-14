import type { SensorResult, SensorType } from '../definitions'

import { afterEach, describe, expect, it, vi } from 'vitest'

import { SensorsWeb } from '../web'

class FakeAccelerometer extends EventTarget {
  static instances: FakeAccelerometer[] = []

  x = 0
  y = 0
  z = 0
  timestamp = 0
  start = vi.fn()
  stop = vi.fn()

  constructor() {
    super()
    FakeAccelerometer.instances.push(this)
  }
}

function stubEventTarget(): EventTarget {
  const target = new EventTarget()
  vi.stubGlobal('addEventListener', target.addEventListener.bind(target))
  vi.stubGlobal('removeEventListener', target.removeEventListener.bind(target))
  return target
}

function createEvent(type: string, properties: Record<string, unknown>, timestamp: number): Event {
  const event = new Event(type)
  Object.defineProperty(event, 'timeStamp', { value: timestamp })
  Object.assign(event, properties)
  return event
}

describe('sensors web', () => {
  afterEach(() => {
    vi.unstubAllGlobals()
    FakeAccelerometer.instances = []
  })

  it('returns undefined when a sensor has no browser source', async () => {
    const plugin = new SensorsWeb()

    await expect(plugin.init({ type: 'TEMPERATURE' })).resolves.toBeUndefined()
  })

  it('reuses an initialized sensor and does not start it twice', async () => {
    vi.stubGlobal('Accelerometer', FakeAccelerometer)
    const plugin = new SensorsWeb()

    await expect(plugin.init({ type: 'ACCELEROMETER', delay: 'GAME' })).resolves.toEqual({
      type: 'ACCELEROMETER',
      delay: 'GAME',
    })
    await expect(plugin.init({ type: 'ACCELEROMETER', delay: 'NORMAL' })).resolves.toEqual({
      type: 'ACCELEROMETER',
      delay: 'GAME',
    })

    await plugin.start({ type: 'ACCELEROMETER' })
    await plugin.start({ type: 'ACCELEROMETER' })

    expect(FakeAccelerometer.instances).toHaveLength(1)
    expect(FakeAccelerometer.instances[0]!.start).toHaveBeenCalledTimes(1)
  })

  it('maps generic sensor readings to the plugin result', async () => {
    vi.stubGlobal('Accelerometer', FakeAccelerometer)
    const plugin = new SensorsWeb()
    const listener = vi.fn<(data: SensorResult) => void>()
    await plugin.addListener('ACCELEROMETER', listener)
    await plugin.init({ type: 'ACCELEROMETER', delay: 'FASTEST' })
    await plugin.start({ type: 'ACCELEROMETER' })

    const sensor = FakeAccelerometer.instances[0]!
    sensor.x = 1
    sensor.y = 2
    sensor.z = 3
    sensor.timestamp = 1000
    sensor.dispatchEvent(new Event('reading'))

    expect(listener).toHaveBeenCalledWith({
      accuracy: 0,
      timestamp: 1_000_000_000,
      values: [1, 2, 3],
    })
  })

  it('stops generic sensor readings when stopped', async () => {
    vi.stubGlobal('Accelerometer', FakeAccelerometer)
    const plugin = new SensorsWeb()
    const listener = vi.fn()
    await plugin.addListener('ACCELEROMETER', listener)
    await plugin.init({ type: 'ACCELEROMETER', delay: 'FASTEST' })
    await plugin.start({ type: 'ACCELEROMETER' })
    const sensor = FakeAccelerometer.instances[0]!
    await plugin.stop({ type: 'ACCELEROMETER' })
    listener.mockClear()

    sensor.dispatchEvent(new Event('reading'))

    expect(sensor.stop).toHaveBeenCalledOnce()
    expect(listener).not.toHaveBeenCalled()
  })

  it('removes fallback event listeners when stopped', async () => {
    const removeEventListener = vi.fn()
    vi.stubGlobal('addEventListener', vi.fn())
    vi.stubGlobal('removeEventListener', removeEventListener)
    vi.stubGlobal('ondevicemotion', null)
    const plugin = new SensorsWeb()
    await plugin.init({ type: 'ACCELEROMETER', delay: 'FASTEST' })
    await plugin.start({ type: 'ACCELEROMETER' })
    await plugin.stop({ type: 'ACCELEROMETER' })

    expect(removeEventListener).toHaveBeenCalledWith('devicemotion', expect.any(Function))
  })

  it('throws a clear error when a generic sensor cannot be constructed', async () => {
    vi.stubGlobal('Accelerometer', class {
      constructor() {
        throw new DOMException('Permissions Policy blocked', 'SecurityError')
      }
    })
    const plugin = new SensorsWeb()
    await plugin.init({ type: 'ACCELEROMETER', delay: 'FASTEST' })

    await expect(plugin.start({ type: 'ACCELEROMETER' })).rejects.toThrow(
      'Sensor Accelerometer is not available in this browser: Permissions Policy blocked',
    )
  })

  it('stops a sensor when the browser reports an error', async () => {
    vi.stubGlobal('Accelerometer', FakeAccelerometer)
    const plugin = new SensorsWeb()
    const listener = vi.fn()
    await plugin.addListener('ACCELEROMETER', listener)
    await plugin.init({ type: 'ACCELEROMETER', delay: 'FASTEST' })
    await plugin.start({ type: 'ACCELEROMETER' })
    const sensor = FakeAccelerometer.instances[0]!

    sensor.dispatchEvent(new Event('error'))
    sensor.dispatchEvent(new Event('reading'))

    expect(sensor.stop).toHaveBeenCalledOnce()
    expect(listener).not.toHaveBeenCalled()
  })

  it('falls back to DeviceMotion for accelerometer data', async () => {
    const target = stubEventTarget()
    vi.stubGlobal('ondevicemotion', null)
    const plugin = new SensorsWeb()
    const listener = vi.fn()
    await plugin.addListener('ACCELEROMETER', listener)
    await plugin.init({ type: 'ACCELEROMETER', delay: 'FASTEST' })
    await plugin.start({ type: 'ACCELEROMETER' })

    target.dispatchEvent(createEvent('devicemotion', {
      accelerationIncludingGravity: { x: 1, y: 2, z: 3 },
    }, 1000))

    expect(listener).toHaveBeenCalledWith({
      accuracy: 0,
      timestamp: 1_000_000_000,
      values: [1, 2, 3],
    })
  })

  it('maps DeviceMotion rotation rates to radians', async () => {
    const target = stubEventTarget()
    vi.stubGlobal('ondevicemotion', null)
    const plugin = new SensorsWeb()
    const listener = vi.fn()
    await plugin.addListener('GYROSCOPE', listener)
    await plugin.init({ type: 'GYROSCOPE', delay: 'FASTEST' })
    await plugin.start({ type: 'GYROSCOPE' })

    target.dispatchEvent(createEvent('devicemotion', {
      rotationRate: { alpha: 90, beta: 180, gamma: 270 },
    }, 1000))

    const result = listener.mock.calls[0]![0] as SensorResult
    expect(result.values[0]).toBeCloseTo(Math.PI)
    expect(result.values[1]).toBeCloseTo(3 * Math.PI / 2)
    expect(result.values[2]).toBeCloseTo(Math.PI / 2)
  })

  it('converts DeviceOrientation angles to a quaternion', async () => {
    const target = stubEventTarget()
    vi.stubGlobal('ondeviceorientation', null)
    const plugin = new SensorsWeb()
    const listener = vi.fn()
    await plugin.addListener('RELATIVE_ORIENTATION', listener)
    await plugin.init({ type: 'RELATIVE_ORIENTATION', delay: 'FASTEST' })
    await plugin.start({ type: 'RELATIVE_ORIENTATION' })

    target.dispatchEvent(createEvent('deviceorientation', {
      absolute: false,
      alpha: 90,
      beta: 0,
      gamma: 0,
    }, 1000))

    const result = listener.mock.calls[0]![0] as SensorResult
    expect(result.values[0]).toBeCloseTo(0)
    expect(result.values[1]).toBeCloseTo(0)
    expect(result.values[2]).toBeCloseTo(Math.SQRT1_2)
    expect(result.values[3]).toBeCloseTo(Math.SQRT1_2)
  })

  it('uses relative orientation for rotation vector when no absolute event exists', async () => {
    const target = stubEventTarget()
    vi.stubGlobal('ondeviceorientation', null)
    const plugin = new SensorsWeb()
    const listener = vi.fn()
    await plugin.addListener('ROTATION_VECTOR', listener)
    await plugin.init({ type: 'ROTATION_VECTOR', delay: 'FASTEST' })
    await plugin.start({ type: 'ROTATION_VECTOR' })

    target.dispatchEvent(createEvent('deviceorientation', {
      absolute: false,
      alpha: 90,
      beta: 0,
      gamma: 0,
    }, 1000))

    const result = listener.mock.calls[0]![0] as SensorResult
    expect(result.values[2]).toBeCloseTo(Math.SQRT1_2)
    expect(result.values[3]).toBeCloseTo(Math.SQRT1_2)
  })

  it('throttles orientation fallback events to the requested delay', async () => {
    const target = stubEventTarget()
    vi.stubGlobal('ondeviceorientation', null)
    const plugin = new SensorsWeb()
    const listener = vi.fn()
    await plugin.addListener('RELATIVE_ORIENTATION', listener)
    await plugin.init({ type: 'RELATIVE_ORIENTATION', delay: 'NORMAL' })
    await plugin.start({ type: 'RELATIVE_ORIENTATION' })

    target.dispatchEvent(createEvent('deviceorientation', { alpha: 0, beta: 0, gamma: 0 }, 1000))
    target.dispatchEvent(createEvent('deviceorientation', { alpha: 10, beta: 0, gamma: 0 }, 1100))
    target.dispatchEvent(createEvent('deviceorientation', { alpha: 20, beta: 0, gamma: 0 }, 1300))

    expect(listener).toHaveBeenCalledTimes(2)
  })

  it('requires an absolute orientation event for absolute orientation', async () => {
    const target = stubEventTarget()
    vi.stubGlobal('ondeviceorientation', null)
    const plugin = new SensorsWeb()
    const listener = vi.fn()
    await plugin.addListener('ABSOLUTE_ORIENTATION', listener)
    await plugin.init({ type: 'ABSOLUTE_ORIENTATION', delay: 'FASTEST' })
    await plugin.start({ type: 'ABSOLUTE_ORIENTATION' })

    target.dispatchEvent(createEvent('deviceorientation', {
      absolute: false,
      alpha: 90,
      beta: 0,
      gamma: 0,
    }, 1000))
    expect(listener).not.toHaveBeenCalled()

    target.dispatchEvent(createEvent('deviceorientation', {
      absolute: true,
      alpha: 90,
      beta: 0,
      gamma: 0,
    }, 2000))
    expect(listener).toHaveBeenCalledTimes(1)
  })

  it('derives step counts from acceleration changes', async () => {
    const target = stubEventTarget()
    vi.stubGlobal('ondevicemotion', null)
    const plugin = new SensorsWeb()
    const listener = vi.fn()
    await plugin.addListener('STEP_COUNTER', listener)
    await plugin.init({ type: 'STEP_COUNTER', delay: 'FASTEST' })
    await plugin.start({ type: 'STEP_COUNTER' })

    target.dispatchEvent(createEvent('devicemotion', {
      accelerationIncludingGravity: { x: 0, y: 0, z: 11.5 },
    }, 1000))
    target.dispatchEvent(createEvent('devicemotion', {
      accelerationIncludingGravity: { x: 0, y: 0, z: 9.8 },
    }, 1100))
    target.dispatchEvent(createEvent('devicemotion', {
      accelerationIncludingGravity: { x: 0, y: 0, z: 11.5 },
    }, 1400))

    expect(listener).toHaveBeenNthCalledWith(1, expect.objectContaining({ values: [1] }))
    expect(listener).toHaveBeenNthCalledWith(2, expect.objectContaining({ values: [2] }))

    await plugin.stop({ type: 'STEP_COUNTER' })
    await plugin.start({ type: 'STEP_COUNTER' })
    target.dispatchEvent(createEvent('devicemotion', {
      accelerationIncludingGravity: { x: 0, y: 0, z: 11.5 },
    }, 2000))

    expect(listener).toHaveBeenNthCalledWith(3, expect.objectContaining({ values: [3] }))
  })

  it('reports available sensors based on browser APIs', async () => {
    vi.stubGlobal('Accelerometer', FakeAccelerometer)
    const plugin = new SensorsWeb()

    const { sensors } = await plugin.getAvailableSensors()

    expect(sensors).toContain('ACCELEROMETER')
    expect(sensors).toContain('MOTION_DETECTOR')
    expect(sensors).toContain('STEP_COUNTER')
    expect(sensors).not.toContain('TEMPERATURE')
  })

  it('reports granted permissions from the Permissions API', async () => {
    vi.stubGlobal('navigator', {
      permissions: {
        query: vi.fn().mockResolvedValue({ state: 'granted' }),
      },
    })
    const plugin = new SensorsWeb()

    await expect(plugin.checkPermissions()).resolves.toEqual({ sensors: 'granted' })
  })

  it('does not fail on unsupported permission names', async () => {
    vi.stubGlobal('navigator', {
      permissions: {
        query: vi.fn().mockRejectedValue(new TypeError('Unsupported permission')),
      },
    })
    const plugin = new SensorsWeb()

    await expect(plugin.checkPermissions()).resolves.toEqual({ sensors: 'prompt' })
  })

  it('prompts when the Permissions API is unavailable', async () => {
    vi.stubGlobal('navigator', {})
    const plugin = new SensorsWeb()

    await expect(plugin.checkPermissions()).resolves.toEqual({ sensors: 'prompt' })
  })

  it('checks only permissions needed for the given sensor', async () => {
    const query = vi.fn(({ name }: { name: string }) => Promise.resolve({
      state: name === 'accelerometer' ? 'granted' : 'denied',
    }))
    vi.stubGlobal('navigator', {
      permissions: { query },
    })
    const plugin = new SensorsWeb()

    await expect(plugin.checkPermissions({ type: 'ACCELEROMETER' })).resolves.toEqual({ sensors: 'granted' })
    expect(query).toHaveBeenCalledTimes(1)
    expect(query).toHaveBeenCalledWith({ name: 'accelerometer' })
  })

  it('requests only permissions needed for the given sensor', async () => {
    vi.stubGlobal('navigator', {
      permissions: {
        query: vi.fn(({ name }: { name: string }) => Promise.resolve({
          state: name === 'accelerometer' ? 'granted' : 'denied',
        })),
      },
    })
    const plugin = new SensorsWeb()

    await expect(plugin.requestPermissions({ type: 'ACCELEROMETER' })).resolves.toEqual({ sensors: 'granted' })
  })

  it('requests iOS motion permission', async () => {
    vi.stubGlobal('navigator', undefined)
    vi.stubGlobal('DeviceMotionEvent', {
      requestPermission: vi.fn().mockResolvedValue('granted'),
    })
    const plugin = new SensorsWeb()

    await expect(plugin.requestPermissions({ type: 'ACCELEROMETER' })).resolves.toEqual({ sensors: 'granted' })
  })

  it('stops all sensors when all listeners are removed', async () => {
    vi.stubGlobal('Accelerometer', FakeAccelerometer)
    const plugin = new SensorsWeb()
    await plugin.addListener('ACCELEROMETER', vi.fn())
    await plugin.init({ type: 'ACCELEROMETER', delay: 'FASTEST' })
    await plugin.start({ type: 'ACCELEROMETER' })
    const sensor = FakeAccelerometer.instances[0]!

    await plugin.removeAllListeners()

    expect(sensor.stop).toHaveBeenCalledOnce()
  })

  it('throws when starting a sensor that was not initialized', async () => {
    const plugin = new SensorsWeb()

    await expect(plugin.start({ type: 'ACCELEROMETER' })).rejects.toThrow('not initialized')
  })

  it('exposes the same type list for every supported sensor', async () => {
    vi.stubGlobal('ondevicemotion', null)
    const plugin = new SensorsWeb()

    const { sensors } = await plugin.getAvailableSensors()
    const expected: SensorType[] = ['ACCELEROMETER', 'LINEAR_ACCELERATION', 'GRAVITY', 'GYROSCOPE', 'MOTION_DETECTOR', 'SIGNIFICANT_MOTION', 'STATIONARY_DETECTOR', 'STEP_COUNTER', 'STEP_DETECTOR']

    expect(sensors).toEqual(expect.arrayContaining(expected))
  })
})
