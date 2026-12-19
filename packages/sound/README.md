# Capacitor Plugin - Sound

Read relative microphone sound levels as amplitude and decibels.

Supported Android version: `26+`\
Supported iOS version: `16.0+`\
Supported Browsers: `Modern browsers with getUserMedia and the Web Audio API`

## Install

```bash
npm install @danyalwe/capacitor-sound
npx cap sync
```

Android requires the `RECORD_AUDIO` permission in your app's manifest:

```xml
<uses-permission android:name="android.permission.RECORD_AUDIO" />
```

On iOS, add the `NSMicrophoneUsageDescription` key to your app's `Info.plist`:

```xml
<key>NSMicrophoneUsageDescription</key>
<string>This app uses the microphone to measure sound levels.</string>
```

## Example

```ts
import { Sound } from '@danyalwe/capacitor-sound'

const permission = await Sound.checkPermissions()
if (permission.microphone !== 'granted') {
  await Sound.requestPermissions()
}

const listener = await Sound.addListener('soundLevel', (level) => {
  console.log('Amplitude:', level.amplitude)
  console.log('Noise:', level.decibels, 'dB')
})

await Sound.start()

// Later
await Sound.stop()
await listener.remove()
```

## Supported methods

| Name               | Android | iOS | Web |
| :----------------- | :------ | :-- | :-- |
| checkPermissions   | ✅      | ✅  | ✅  |
| requestPermissions | ✅      | ✅  | ✅  |
| start              | ✅      | ✅  | ✅  |
| stop               | ✅      | ✅  | ✅  |
| addListener        | ✅      | ✅  | ✅  |
| removeAllListeners | ✅      | ✅  | ✅  |

## Platform notes

- Readings are relative and uncalibrated: `amplitude` is a peak value scaled to `0–32767`, and `decibels` is calculated as `20 * log10(amplitude / 2700)`. Negative values are expected for very quiet sounds. This is not a calibrated SPL meter.
- `soundLevel` events are emitted every 250 ms while the meter is running, or at the `interval` passed to `start()` (50 ms to 5 s). Events with non-finite decibel values, such as silence, are skipped.
- Android reads 16-bit mono PCM from the microphone with `AudioRecord` at 44.1 kHz into memory and reports the peak sample since the last event. No audio is written to disk.
- iOS reads the microphone with an `AVAudioEngine` input tap into memory and scales the peak sample since the last event to the same `0–32767` range. No audio is written to disk. The meter restarts itself after an audio route change, such as plugging in headphones.
- Web requires a secure context and microphone permission through `getUserMedia`. `start()` rejects with a clear error when microphone or Web Audio APIs are unavailable.

## API

<docgen-index>

* [`checkPermissions()`](#checkpermissions)
* [`requestPermissions()`](#requestpermissions)
* [`start(...)`](#start)
* [`stop()`](#stop)
* [`addListener('soundLevel', ...)`](#addlistenersoundlevel-)
* [`removeAllListeners()`](#removealllisteners)
* [Interfaces](#interfaces)
* [Type Aliases](#type-aliases)

</docgen-index>

<docgen-api>
<!--Update the source file JSDoc comments and rerun docgen to update the docs below-->

### checkPermissions()

```typescript
checkPermissions() => Promise<SoundPermissionStatus>
```

Check the current microphone permission state.

**Returns:** <code>Promise&lt;<a href="#soundpermissionstatus">SoundPermissionStatus</a>&gt;</code>

--------------------


### requestPermissions()

```typescript
requestPermissions() => Promise<SoundPermissionStatus>
```

Request microphone permission if it has not been granted yet.

**Returns:** <code>Promise&lt;<a href="#soundpermissionstatus">SoundPermissionStatus</a>&gt;</code>

--------------------


### start(...)

```typescript
start(options?: SoundStartOptions | undefined) => Promise<void>
```

Start capturing microphone sound levels and emit `soundLevel` events at the chosen interval.
A call while the meter runs is ignored: stop it first to change the interval.

| Param         | Type                                                            |
| ------------- | --------------------------------------------------------------- |
| **`options`** | <code><a href="#soundstartoptions">SoundStartOptions</a></code> |

--------------------


### stop()

```typescript
stop() => Promise<void>
```

Stop capturing microphone sound levels and release audio resources.

--------------------


### addListener('soundLevel', ...)

```typescript
addListener(eventName: 'soundLevel', listenerFunc: (event: SoundLevel) => void) => Promise<PluginListenerHandle>
```

Listen for sound level readings while the meter is running.

| Param              | Type                                                                  |
| ------------------ | --------------------------------------------------------------------- |
| **`eventName`**    | <code>'soundLevel'</code>                                             |
| **`listenerFunc`** | <code>(event: <a href="#soundlevel">SoundLevel</a>) =&gt; void</code> |

**Returns:** <code>Promise&lt;<a href="#pluginlistenerhandle">PluginListenerHandle</a>&gt;</code>

--------------------


### removeAllListeners()

```typescript
removeAllListeners() => Promise<void>
```

Remove all listeners and stop capturing sound levels.

--------------------


### Interfaces


#### SoundPermissionStatus

| Prop             | Type                                                        | Description                          |
| ---------------- | ----------------------------------------------------------- | ------------------------------------ |
| **`microphone`** | <code><a href="#permissionstate">PermissionState</a></code> | Current microphone permission state. |


#### PluginListenerHandle

| Prop         | Type                                      |
| ------------ | ----------------------------------------- |
| **`remove`** | <code>() =&gt; Promise&lt;void&gt;</code> |


#### SoundStartOptions

| Prop           | Type                | Description                                                                                                           |
| -------------- | ------------------- | --------------------------------------------------------------------------------------------------------------------- |
| **`interval`** | <code>number</code> | Milliseconds between `soundLevel` events, kept between 50 and 5000. Default: 250. Each event carries the peak since the previous one. |


#### SoundLevel

| Prop            | Type                | Description                                                                               |
| --------------- | ------------------- | ----------------------------------------------------------------------------------------- |
| **`amplitude`** | <code>number</code> | Peak microphone amplitude since the previous reading, scaled to the 16-bit range 0–32767. |
| **`decibels`**  | <code>number</code> | Relative sound level in decibels, calculated as 20 * log10(amplitude / 2700).             |
| **`timestamp`** | <code>number</code> | Unix timestamp in milliseconds when the reading was captured.                             |


### Type Aliases


#### PermissionState

<code>"denied" | "granted" | "prompt"</code>

</docgen-api>
