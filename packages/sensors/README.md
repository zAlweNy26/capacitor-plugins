# Capacitor Plugin - Sensors

Get access to every sensor present in the device!

Supported Android version: `26+`\
Supported iOS version: `16.0+`\
Supported Browsers: `Chromium-based (Generic Sensor API; not Baseline); motion/orientation fallbacks in other browsers`

## Install

```bash
npm install @danyalwe/capacitor-sensors
npx cap sync
```

If you want to use the **`HEART_BEAT`** or **`HEART_RATE`** sensor, you need to request the `BODY_SENSORS` permission in your app:

```xml
<uses-permission android:name="android.permission.BODY_SENSORS" />
```

If you want to use the **`STEP_COUNTER`** or **`STEP_DETECTOR`** sensor, you need to request the `ACTIVITY_RECOGNITION` permission in your app:

```xml
<uses-permission android:name="android.permission.ACTIVITY_RECOGNITION" />
```

On iOS, sensors backed by Core Motion (accelerometer, gyroscope, magnetometer, rotation vectors, orientation, pressure, pedometer and motion activity) require the `NSMotionUsageDescription` key in your app's `Info.plist`:

```xml
<key>NSMotionUsageDescription</key>
<string>This app uses motion data to read the device sensors.</string>
```

## Example

The following example demonstrates how to use the Sensors plugin to access the device's accelerometer:

```ts
import { Sensors } from '@danyalwe/capacitor-sensors'

// Initialize the specific sensor and obtain infos about it
const sensor = await Sensors.init({ type: 'ACCELEROMETER' })

// Start the sensor to begin receiving data
await Sensors.start({ type: 'ACCELEROMETER' })

// Add a listener to receive accelerometer data
Sensors.addListener('ACCELEROMETER', (data) => {
  console.log('Accelerometer data:', data)
})

// Stop the sensor
await Sensors.stop({ type: 'ACCELEROMETER' })
```

## Supported methods

| Name                | Android | iOS | Web |
| :------------------ | :------ | :-- | :-- |
| init                | ✅      | ✅  | ✅  |
| getAvailableSensors | ✅      | ✅  | ✅  |
| start               | ✅      | ✅  | ✅  |
| stop                | ✅      | ✅  | ✅  |
| addListener         | ✅      | ✅  | ✅  |
| removeAllListeners  | ✅      | ✅  | ✅  |
| checkPermissions    | ✅      | ✅  | ✅  |
| requestPermissions  | ✅      | ✅  | ✅  |

## Supported sensors

| Sensors                           | Android | iOS | Web |
| :-------------------------------- | :------ | :-- | :-- |
| **`MOTION_DETECTOR`**             | ✅      | ✅  | ⚠️  |
| **`LINEAR_ACCELERATION`**         | ✅      | ✅  | ✅  |
| **`MAGNETOMETER`**                | ✅      | ✅  | ⚠️  |
| **`GRAVITY`**                     | ✅      | ✅  | ✅  |
| **`GYROSCOPE`**                   | ✅      | ✅  | ✅  |
| **`AMBIENT_LIGHT`**               | ✅      | ❌  | ⚠️  |
| **`ACCELEROMETER`**               | ✅      | ✅  | ✅  |
| **`ABSOLUTE_ORIENTATION`**        | ✅      | ✅  | ⚠️  |
| **`RELATIVE_ORIENTATION`**        | ✅      | ✅  | ✅  |
| **`TEMPERATURE`**                 | ✅      | ❌  | ❌  |
| **`GAME_ROTATION_VECTOR`**        | ✅      | ✅  | ⚠️  |
| **`GEOMAGNETIC_ROTATION_VECTOR`** | ✅      | ✅  | ⚠️  |
| **`HEART_BEAT`**                  | ✅      | ❌  | ❌  |
| **`HEART_RATE`**                  | ✅      | ❌  | ❌  |
| **`POSE_6DOF`**                   | ✅      | ❌  | ❌  |
| **`PRESSURE`**                    | ✅      | ✅  | ❌  |
| **`PROXIMITY`**                   | ✅      | ✅  | ❌  |
| **`RELATIVE_HUMIDITY`**           | ✅      | ❌  | ❌  |
| **`ROTATION_VECTOR`**             | ✅      | ✅  | ⚠️  |
| **`SIGNIFICANT_MOTION`**          | ✅      | ✅  | ⚠️  |
| **`STATIONARY_DETECTOR`**         | ✅      | ✅  | ⚠️  |
| **`STEP_COUNTER`**                | ✅      | ✅  | ⚠️  |
| **`STEP_DETECTOR`**               | ✅      | ✅  | ⚠️  |

✅: Available on the platform (Android sensors, iOS Core Motion/UIDevice, or browser APIs).\
⚠️: Limited on the web: approximated from other events or requiring a Chromium flag; see Web notes.\
❌: No public API on the platform.

## Android notes

- `checkPermissions()` and `requestPermissions()` accept an optional `{ type }` to check or request only the permission needed for that sensor: `HEART_BEAT` and `HEART_RATE` use `BODY_SENSORS`, `STEP_COUNTER` and `STEP_DETECTOR` use `ACTIVITY_RECOGNITION`, while all other sensors need no runtime permission and immediately report `granted`. Without `{ type }`, both permissions are checked or requested together.

## iOS notes

- iOS 16+ is supported through Core Motion and `UIDevice`. `getAvailableSensors()` checks framework and hardware availability, so results vary by device (for example, iPads have no proximity sensor and some devices have no barometer). If a supported sensor's hardware is unavailable, `init()` resolves to `undefined`, like Android. The proximity availability check briefly enables proximity monitoring, which can blank the screen even if you do not use `PROXIMITY`.
- Each active Core Motion sensor owns its own `CMMotionManager`; this is intentional so sensors that need different attitude reference frames can run concurrently.
- Motion & Fitness permission is required for `PRESSURE`, `STEP_COUNTER`, `STEP_DETECTOR`, `MOTION_DETECTOR`, `SIGNIFICANT_MOTION` and `STATIONARY_DETECTOR`. Add `NSMotionUsageDescription` to `Info.plist` and call `requestPermissions()` before starting them. No entitlement is required.
- `ACCELEROMETER`, `GRAVITY` and `LINEAR_ACCELERATION` are converted from Core Motion `g` values to m/s² and sign-flipped to match Android's convention (a device at rest face up reports `+9.80665` on `z` on both platforms). `GYROSCOPE` is in rad/s, `MAGNETOMETER` in µT and `PRESSURE` in hPa (converted from kPa).
- Rotation-vector sensors emit quaternions `[x, y, z, w]`: `ROTATION_VECTOR` uses Core Motion's arbitrary-corrected frame, `GAME_ROTATION_VECTOR` the arbitrary frame and `GEOMAGNETIC_ROTATION_VECTOR` the magnetic-north frame. `ABSOLUTE_ORIENTATION` and `RELATIVE_ORIENTATION` both use the magnetic-north frame and emit Euler angles `[azimuth, pitch, roll]` in radians like Android, remapping Core Motion's yaw/pitch to Android's convention (`azimuth = -yaw - π/2` wrapped to [-π, π], `pitch = -pitch`, `roll` unchanged); the web implementation emits quaternions for orientation sensors instead.
- `delay` maps to Core Motion update intervals: `FASTEST` 10 ms, `GAME` 20 ms, `UI` 62.5 ms and `NORMAL` 200 ms. Event-driven sensors (pressure, pedometer, motion activity and proximity) ignore `delay`.
- `init()` omits `infos` and events omit `accuracy` because Core Motion does not expose public sensor metadata or per-reading accuracy.
- `timestamp` is in nanoseconds since boot. Core Motion data uses the sample timestamp; pedometer and proximity events use the current uptime when delivered.
- `STEP_COUNTER` is cumulative for each `start()` session. `STEP_DETECTOR` reports the number of steps since the previous update. `MOTION_DETECTOR`, `SIGNIFICANT_MOTION` and `STATIONARY_DETECTOR` are approximated from `CMMotionActivity` changes and emit `[1]` when their trigger is detected; `SIGNIFICANT_MOTION` emits once per `start()`.
- Enabling `PROXIMITY` can blank or lock the screen while the sensor is covered, because iOS treats it like a phone call. `AMBIENT_LIGHT`, `TEMPERATURE`, `HEART_BEAT`, `HEART_RATE`, `RELATIVE_HUMIDITY` and `POSE_6DOF` have no public iOS API and reject `init()` with an error.

## Web notes

- Chromium browsers can use the Generic Sensor API, which is not Baseline. `AMBIENT_LIGHT` and `MAGNETOMETER` additionally require the Chromium `#enable-generic-sensor-extra-classes` flag. Other browsers use `devicemotion` and `deviceorientation` fallbacks when available.
- A secure context is required; `AMBIENT_LIGHT`, `MAGNETOMETER` and orientation sensors can be blocked by Permissions Policy.
- `ABSOLUTE_ORIENTATION` and `GEOMAGNETIC_ROTATION_VECTOR` emit only when the orientation event reports `absolute: true` (or `deviceorientationabsolute` is available). Safari may report these sensors as available but not emit data. `ROTATION_VECTOR` falls back to relative orientation.
- `delay` is mapped to a target frequency: `FASTEST` uncapped, `GAME` 50 Hz, `UI` ~16 Hz and `NORMAL` 5 Hz.
- `getAvailableSensors()` reports API availability, not physical hardware.
- `init()` omits `infos` on the web because browsers do not expose sensor metadata. `accuracy` is always `0`.
- `timestamp` is reported in nanoseconds, like Android, but based on the browser page timeline rather than device boot time.
- `MOTION_DETECTOR`, `SIGNIFICANT_MOTION`, `STATIONARY_DETECTOR`, `STEP_DETECTOR` and `STEP_COUNTER` are derived heuristically from accelerometer data. Step counts start from page load and are approximate.
- Rotation vectors are derived from orientation events. `TEMPERATURE`, `PRESSURE`, `PROXIMITY`, `RELATIVE_HUMIDITY`, `POSE_6DOF`, `HEART_BEAT` and `HEART_RATE` have no standard web API. Heart rate would require Web Bluetooth with a user-selected device, which is not implemented.
- On iOS, motion/orientation permission must be requested from a user gesture with `requestPermissions()` before starting a sensor. Pass `{ type }` to request only the permission needed for that sensor and avoid sequential motion/orientation prompts. Chrome 151+ also exposes `requestPermission()`; other browsers may not.
- Generic sensor construction can fail because of Permissions Policy or unavailable hardware; `start()` rejects with a descriptive error. A sensor `error` event stops that sensor.

## API

<docgen-index>

* [Interfaces](#interfaces)
* [Type Aliases](#type-aliases)

</docgen-index>

<docgen-api>
<!--Update the source file JSDoc comments and rerun docgen to update the docs below-->

The Sensors Plugin interface.

### Interfaces


#### SensorOptions

Represents the options for a sensor.

| Prop        | Type                                                | Description                        |
| ----------- | --------------------------------------------------- | ---------------------------------- |
| **`type`**  | <code><a href="#sensortype">SensorType</a></code>   | The type of sensor to use.         |
| **`delay`** | <code><a href="#sensordelay">SensorDelay</a></code> | The delay between sensor readings. |


#### SensorData

Represents the data returned by a sensor, including any additional information about the sensor.

| Prop        | Type                                                |
| ----------- | --------------------------------------------------- |
| **`infos`** | <code><a href="#sensorinfos">SensorInfos</a></code> |


#### SensorInfos

Interface representing sensor information.

| Prop             | Type                | Description                                                |
| ---------------- | ------------------- | ---------------------------------------------------------- |
| **`name`**       | <code>string</code> | The name of the sensor.                                    |
| **`vendor`**     | <code>string</code> | The vendor of the sensor.                                  |
| **`version`**    | <code>number</code> | The version of the sensor.                                 |
| **`type`**       | <code>number</code> | The type of the sensor.                                    |
| **`maxRange`**   | <code>number</code> | The maximum range of the sensor in sensor units.           |
| **`resolution`** | <code>number</code> | The resolution of the sensor in sensor units.              |
| **`power`**      | <code>number</code> | The power consumption of the sensor in milliamperes.       |
| **`minDelay`**   | <code>number</code> | The minimum delay between sensor readings in microseconds. |
| **`maxDelay`**   | <code>number</code> | The maximum delay between sensor readings in microseconds. |


#### SensorPermissionOptions

Represents the options for checking or requesting sensor permissions.

| Prop       | Type                                              | Description                                             |
| ---------- | ------------------------------------------------- | ------------------------------------------------------- |
| **`type`** | <code><a href="#sensortype">SensorType</a></code> | The type of sensor to check or request permissions for. |


#### SensorsPermissionStatus

Interface representing the permission status for the sensors.

| Prop          | Type                                                        |
| ------------- | ----------------------------------------------------------- |
| **`sensors`** | <code><a href="#permissionstate">PermissionState</a></code> |


#### SensorResult

Represents the result of a sensor reading.

| Prop            | Type                  | Description                                        |
| --------------- | --------------------- | -------------------------------------------------- |
| **`accuracy`**  | <code>number</code>   | The accuracy of the sensor reading, if available.  |
| **`timestamp`** | <code>number</code>   | The timestamp of the sensor reading, if available. |
| **`values`**    | <code>number[]</code> | The values obtained from the sensor reading.       |


#### PluginListenerHandle

| Prop         | Type                                      |
| ------------ | ----------------------------------------- |
| **`remove`** | <code>() =&gt; Promise&lt;void&gt;</code> |


### Type Aliases


#### SensorType

<code>(typeof SensorTypes)[number]</code>


#### SensorDelay

<code>(typeof SensorDelays)[number]</code>


#### PermissionState

<code>"denied" | "granted" | "prompt"</code>

</docgen-api>
