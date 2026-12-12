# Capacitor Plugin - Sensors

Get access to every sensor present in the device!

Supported Android version: `24+`\
Supported iOS version: `Not supported`\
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

## Todos

- [ ] Add support for iOS

## Supported methods

| Name                | Android | iOS | Web |
| :------------------ | :------ | :-- | :-- |
| init                | ✅      | ❌  | ✅  |
| getAvailableSensors | ✅      | ❌  | ✅  |
| start               | ✅      | ❌  | ✅  |
| stop                | ✅      | ❌  | ✅  |
| addListener         | ✅      | ❌  | ✅  |
| removeAllListeners  | ✅      | ❌  | ✅  |
| checkPermissions    | ✅      | ❌  | ✅  |
| requestPermissions  | ✅      | ❌  | ✅  |

## Supported sensors

| Sensors                           | Android | iOS | Web |
| :-------------------------------- | :------ | :-- | :-- |
| **`MOTION_DETECTOR`**             | ✅      | ❌  | ⚠️  |
| **`LINEAR_ACCELERATION`**         | ✅      | ❌  | ✅  |
| **`MAGNETOMETER`**                | ✅      | ❌  | ⚠️  |
| **`GRAVITY`**                     | ✅      | ❌  | ✅  |
| **`GYROSCOPE`**                   | ✅      | ❌  | ✅  |
| **`AMBIENT_LIGHT`**               | ✅      | ❌  | ⚠️  |
| **`ACCELEROMETER`**               | ✅      | ❌  | ✅  |
| **`ABSOLUTE_ORIENTATION`**        | ✅      | ❌  | ⚠️  |
| **`RELATIVE_ORIENTATION`**        | ✅      | ❌  | ✅  |
| **`TEMPERATURE`**                 | ✅      | ❌  | ❌  |
| **`GAME_ROTATION_VECTOR`**        | ✅      | ❌  | ⚠️  |
| **`GEOMAGNETIC_ROTATION_VECTOR`** | ✅      | ❌  | ⚠️  |
| **`HEART_BEAT`**                  | ✅      | ❌  | ❌  |
| **`HEART_RATE`**                  | ✅      | ❌  | ❌  |
| **`POSE_6DOF`**                   | ✅      | ❌  | ❌  |
| **`PRESSURE`**                    | ✅      | ❌  | ❌  |
| **`PROXIMITY`**                   | ✅      | ❌  | ❌  |
| **`RELATIVE_HUMIDITY`**           | ✅      | ❌  | ❌  |
| **`ROTATION_VECTOR`**             | ✅      | ❌  | ⚠️  |
| **`SIGNIFICANT_MOTION`**          | ✅      | ❌  | ⚠️  |
| **`STATIONARY_DETECTOR`**         | ✅      | ❌  | ⚠️  |
| **`STEP_COUNTER`**                | ✅      | ❌  | ⚠️  |
| **`STEP_DETECTOR`**               | ✅      | ❌  | ⚠️  |

✅: Available through the Generic Sensor API or browser motion/orientation events.\
⚠️: Limited on the web: approximated from other events or requiring a Chromium flag; see Web notes.\
❌: No standard browser API.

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
