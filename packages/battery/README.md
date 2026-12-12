# Capacitor Plugin - Battery

Get access to every info about the device battery!

Supported Android version: `24+`\
Supported iOS version: `15.0+ (partial support)`\
Supported Browsers: `Chromium-based only (Battery Status API; not Baseline)`

## Install

```bash
npm install @danyalwe/capacitor-battery
npx cap sync
```

## Supported methods

| Name               | Android | iOS | Web |
| :----------------- | :------ | :-- | :-- |
| getInfos           | ✅      | ✅  | ✅  |
| start              | ✅      | ✅  | ✅  |
| stop               | ✅      | ✅  | ✅  |
| addListener        | ✅      | ✅  | ✅  |
| removeAllListeners | ✅      | ✅  | ✅  |

## Supported properties

| Property              | Android | iOS | Web |
| :-------------------- | :------ | :-- | :-- |
| **`currentCapacity`** | ✅      | ❌  | ❌  |
| **`totalCapacity`**   | ✅      | ❌  | ❌  |
| **`realPercentage`**  | ✅      | ❌  | ❌  |
| **`technology`**      | ✅      | ❌  | ❌  |
| **`temperature`**     | ✅      | ❌  | ❌  |
| **`voltage`**         | ✅      | ❌  | ❌  |
| **`amperage`**        | ✅      | ❌  | ❌  |
| **`wattage`**         | ✅      | ❌  | ❌  |
| **`health`**          | ✅      | ❌  | ❌  |
| **`status`**          | ✅      | ✅  | ✅  |
| **`chargeMode`**      | ✅      | ⚠️  | ❌  |
| **`level`**           | ✅      | ✅  | ✅  |
| **`hasBattery`**      | ✅      | ✅  | ⚠️  |
| **`isCharging`**      | ✅      | ✅  | ✅  |
| **`chargingTime`**    | ❌      | ⚠️  | ✅  |
| **`dischargingTime`** | ❌      | ⚠️  | ✅  |

⚠️: Limited or approximate value; see the platform notes.

## iOS notes

- Uses only public `UIDevice` battery APIs available since iOS 15. No private APIs or entitlements are required.
- `level` is `batteryLevel × 100`, rounded and clamped to `0–100`. Devices and simulators that report an unknown level (`-1`) produce `0`.
- `isCharging` is `true` for the `charging` and `full` states. `status` maps to `CHARGING`, `FULL`, `DISCHARGING` for the unplugged state, or `UNKNOWN`.
- `chargeMode` cannot distinguish AC, USB, dock or wireless charging: it is `NONE` when unplugged and `UNKNOWN` otherwise.
- `chargingTime` and `dischargingTime` are always `0` because iOS exposes no public estimate.
- `totalCapacity` is `0` and `technology` is `"Unknown"` because iOS exposes no public API for them.
- `hasBattery` is `batteryLevel >= 0`; simulators often report `-1`, so they return `false`.
- `currentCapacity`, `realPercentage`, `temperature`, `voltage`, `amperage`, `wattage` and `health` are unavailable on iOS and omitted from `batteryChange` events.
- `start()` enables battery monitoring, emits an initial `batteryChange` reading, then emits on every level or state change. `stop()` and `removeAllListeners()` remove observers and disable monitoring.

## Web notes

- Uses the Battery Status API, available in Chromium-based browsers over a secure context. Access can be blocked by Permissions Policy. The API is not Baseline and is not available in Firefox or Safari.
- When the API is unavailable, `getInfos()` and `start()` throw an unavailable error instead of returning partial data.
- `level` is converted to 0-100 and `chargingTime`/`dischargingTime` from seconds to minutes. Unavailable or infinite times are reported as `0`.
- `status` is derived: `FULL` when charging at 100%, `CHARGING` when charging, otherwise `DISCHARGING`.
- `getInfos()` returns `totalCapacity: 0` and `technology: 'Unknown'`. `hasBattery` is a heuristic (`!isCharging || level < 1`) and can be a false negative on a full, AC-powered device.
- `currentCapacity`, `realPercentage`, `temperature`, `voltage`, `amperage`, `wattage`, `health` and `chargeMode` are not exposed by browsers.

## API

<docgen-index>

* [Interfaces](#interfaces)
* [Type Aliases](#type-aliases)

</docgen-index>

<docgen-api>
<!--Update the source file JSDoc comments and rerun docgen to update the docs below-->

Represents the BatteryPlugin interface.

### Interfaces


#### BatteryInfo

Represents the battery information of the device.

| Prop                | Type                 | Description                              |
| ------------------- | -------------------- | ---------------------------------------- |
| **`totalCapacity`** | <code>number</code>  | The total battery capacity (in mAh).     |
| **`technology`**    | <code>string</code>  | The technology used in the battery.      |
| **`hasBattery`**    | <code>boolean</code> | Whether the device has a battery or not. |


#### BatteryData

Represents the battery data that can change over time.

| Prop                  | Type                                                            | Description                                                                      |
| --------------------- | --------------------------------------------------------------- | -------------------------------------------------------------------------------- |
| **`level`**           | <code>number</code>                                             | The current battery level as a percentage (0-100).                               |
| **`isCharging`**      | <code>boolean</code>                                            | Whether the device is currently charging or not.                                 |
| **`chargingTime`**    | <code>number</code>                                             | The estimated time remaining until the battery is fully charged (in minutes).    |
| **`dischargingTime`** | <code>number</code>                                             | The estimated time remaining until the battery is fully discharged (in minutes). |
| **`currentCapacity`** | <code>number</code>                                             | The current battery capacity (in mAh).                                           |
| **`realPercentage`**  | <code>number</code>                                             | The real battery percentage, which may differ from the reported percentage.      |
| **`temperature`**     | <code>number</code>                                             | The current temperature of the battery (in Celsius).                             |
| **`voltage`**         | <code>number</code>                                             | The current voltage of the battery (in volts).                                   |
| **`amperage`**        | <code>number</code>                                             | The current amperage of the battery (in amperes).                                |
| **`wattage`**         | <code>number</code>                                             | The current wattage of the battery (in watts).                                   |
| **`health`**          | <code><a href="#batteryhealth">BatteryHealth</a></code>         | The health status of the battery.                                                |
| **`status`**          | <code><a href="#batterystatus">BatteryStatus</a></code>         | The status of the battery.                                                       |
| **`chargeMode`**      | <code><a href="#batterychargemode">BatteryChargeMode</a></code> | The charging mode of the battery.                                                |


#### PluginListenerHandle

| Prop         | Type                                      |
| ------------ | ----------------------------------------- |
| **`remove`** | <code>() =&gt; Promise&lt;void&gt;</code> |


### Type Aliases


#### BatteryHealth

<code>(typeof BatteryHealths)[number]</code>


#### BatteryStatus

<code>(typeof BatteryStatuses)[number]</code>


#### BatteryChargeMode

<code>(typeof BatteryChargeModes)[number]</code>

</docgen-api>
