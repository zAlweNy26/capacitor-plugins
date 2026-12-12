# Capacitor Plugin - SystemInfo

Get access to every info about the device software and hardware!

Supported Android version: `24+`\
Supported iOS version: `15.0+ (partial support)`\
Supported Browsers: `All browsers (extended details in Chromium-based only)`

## Install

```bash
npm install @danyalwe/capacitor-systeminfo
npx cap sync
```

## Todos

- [ ] Add CPU usage

## Example

The following example demonstrates how to use the SystemInfo plugin to access the device's info:

```ts
import { SystemInfo } from '@danyalwe/capacitor-systeminfo'

// Get all system informations
const info = await SystemInfo.getInfos()

// Add a listener to receive used ram, hdd and sd every second
SystemInfo.addListener('runtimeChange', (data) => {
  console.log('Runtime data:', data)
})

// Be sure to start ALWAYS AFTER adding the listener
await SystemInfo.start()

// Stop the listener
await SystemInfo.stop()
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

| SoftwareInfos           | Android | iOS | Web |
| :---------------------- | :------ | :-- | :-- |
| **`osName`**            | ✅      | ✅  | ✅  |
| **`osVersion`**         | ✅      | ✅  | ✅  |
| **`brandName`**         | ✅      | ✅  | ✅  |
| **`sdkVersion`**        | ✅      | ❌  | ⚠️  |
| **`sdkName`**           | ✅      | ❌  | ⚠️  |
| **`securityPatch`**     | ✅      | ❌  | ❌  |
| **`uiVersion`**         | ✅      | ❌  | ❌  |
| **`deviceID`**          | ✅      | ✅  | ❌  |
| **`boardName`**         | ✅      | ✅  | ❌  |
| **`bootloaderVersion`** | ✅      | ❌  | ❌  |
| **`supportedABIs`**     | ✅      | ❌  | ⚠️  |

| HardwareInfos       | Android | iOS | Web |
| :------------------ | :------ | :-- | :-- |
| **`manufacturer`**  | ✅      | ✅  | ✅  |
| **`features`**      | ✅      | ✅  | ✅  |
| **`totalCores`**    | ✅      | ✅  | ✅  |
| **`totalRAM`**      | ✅      | ✅  | ⚠️  |
| **`totalHDD`**      | ✅      | ✅  | ⚠️  |
| **`totalSD`**       | ✅      | ❌  | ❌  |
| **`modelID`**       | ✅      | ✅  | ⚠️  |
| **`modelCodeName`** | ✅      | ❌  | ❌  |
| **`cpuModel`**      | ✅      | ❌  | ❌  |
| **`cpuCores`**      | ✅      | ❌  | ❌  |

| RuntimeInfos  | Android | iOS | Web |
| :------------ | :------ | :-- | :-- |
| **`usedRAM`** | ✅      | ✅  | ⚠️  |
| **`usedHDD`** | ✅      | ✅  | ⚠️  |
| **`usedSD`**  | ✅      | ⚠️  | ❌  |

✅: Reported directly or through a close platform equivalent.\
⚠️: Limited or approximate value; see the platform notes.\
❌: Not available through a public API on the platform.

## iOS notes

- Uses only public iOS 15+ APIs (`UIDevice`, `ProcessInfo`, `FileManager`, Mach `host_statistics64`, `LocalAuthentication`, `CoreNFC`, `AVAudioSession`, `GameController` and `CoreLocation`). No private APIs or entitlements are required.
- `osVersion` is `UIDevice.current.systemVersion`. `deviceID` is `identifierForVendor`, so it is omitted while the value is unavailable and changes once all apps from the same vendor are removed from the device.
- `modelID` is the `hw.machine` sysctl value (for example `iPhone15,2`) and `boardName` is `hw.model`.
- `sdkVersion`, `sdkName`, `securityPatch`, `uiVersion` and `bootloaderVersion` are Android-only concepts with no iOS equivalent. `supportedABIs` is omitted because iOS apps do not use Android-style ABIs.
- `totalRAM` is `ProcessInfo.physicalMemory` and `totalCores` is `ProcessInfo.activeProcessorCount` (the cores currently available to the process).
- `totalHDD` is the total capacity of the app's data volume from `FileManager`. `usedHDD` is `totalHDD - volumeAvailableCapacityForImportantUsage` (falling back to `volumeAvailableCapacity` when the important-usage value is unavailable), so it may understate usage because iOS may report reclaimable space as available.
- `usedRAM` is `physicalMemory - free_pages × pageSize`, read through `host_statistics64` (`vm_statistics64` and `host_page_size`). The free page list includes speculative pages and inactive pages are counted as used, so this reflects whole-device memory rather than just this app.
- `modelCodeName`, `cpuModel`, `cpuCores` and `totalSD` have no public iOS API and are omitted. `usedSD` is always `0` because iOS devices have no SD card.
- Features are detected without triggering a permission prompt. `wifi`, `touchscreen` and `speaker` are always reported. `camera` uses `UIImagePickerController.isSourceTypeAvailable(.camera)`, `microphone` uses `AVAudioSession.isInputAvailable`, `nfc` uses `NFCNDEFReaderSession.readingAvailable`, `gps` uses `CLLocationManager.locationServicesEnabled()`, `gamepad` requires an already connected `GCController`, and `face`/`fingerprint` come from `LAContext` biometry.
- `bluetooth`, `bluetoothLowEnergy` and `ethernet` are omitted because Core Bluetooth and local network access require permissions/entitlements and cannot be checked silently.
- Reading these capabilities requires no `Info.plist` usage description. Apps that later use the camera, microphone, location or Face ID themselves must add the corresponding usage keys.
- `totalHDD` and `usedHDD` use Apple's disk-space APIs (`volumeTotalCapacityKey`, `volumeAvailableCapacityForImportantUsageKey` and `volumeAvailableCapacityKey`), which are required-reason APIs. Declare `NSPrivacyAccessedAPICategoryDiskSpace` with an appropriate reason (for example `85F4.1` when displaying the values to the user) in your app's `PrivacyInfo.xcprivacy`; the plugin does not ship its own privacy manifest.
- `start()` emits an initial `runtimeChange` event and then one every second; `stop()` and `removeAllListeners()` cancel the timer.

## Web notes

- Static information uses `navigator.userAgentData` where available (Chromium, secure context) and falls back to the `platform` package.
- `totalRAM` is converted from `navigator.deviceMemory` (GiB) to bytes, but browsers cap and round the value. `navigator.deviceMemory` is Chromium-only; other browsers report `0`.
- `totalHDD` is the storage quota available to the origin (`navigator.storage.estimate().quota`), not the physical disk size. `storage.estimate()` requires Safari 17+; older Safari reports `0`. Firefox reports a group quota rather than an origin-specific quota.
- Runtime monitoring polls once per second and skips overlapping polls. `usedHDD` is the origin's storage usage, not device-wide disk usage. `usedRAM` is the JS heap size from the non-standard Chromium `performance.memory` API, not device RAM (0 in other browsers). `usedSD` is always `0`.
- `sdkVersion`, `sdkName` and `supportedABIs` are derived from Chromium Android user-agent data; `modelID` is available on Android Chromium.
- Features are detected from available browser APIs. `wifi` and `ethernet` reflect the current connection type. `bluetoothLowEnergy` is reported when Web Bluetooth is available. `fingerprint` and `face` cannot be distinguished, so they are not reported.
- Fields not exposed by browsers: `securityPatch`, `uiVersion`, `deviceID`, `boardName`, `bootloaderVersion`, `modelCodeName`, `cpuModel`, `cpuCores` and `totalSD`.

## API

<docgen-index>

* [Interfaces](#interfaces)
* [Type Aliases](#type-aliases)

</docgen-index>

<docgen-api>
<!--Update the source file JSDoc comments and rerun docgen to update the docs below-->

Interface for the System Info plugin

### Interfaces


#### SoftwareInfo

Represents software information about a device.

| Prop                    | Type                  | Description                            |
| ----------------------- | --------------------- | -------------------------------------- |
| **`osName`**            | <code>string</code>   | The name of the operating system.      |
| **`osVersion`**         | <code>string</code>   | The version of the operating system.   |
| **`brandName`**         | <code>string</code>   | The name of the device brand.          |
| **`sdkVersion`**        | <code>number</code>   | The version of the SDK.                |
| **`sdkName`**           | <code>string</code>   | The name of the SDK.                   |
| **`securityPatch`**     | <code>string</code>   | The security patch level.              |
| **`uiVersion`**         | <code>string</code>   | The version of the UI.                 |
| **`deviceID`**          | <code>string</code>   | The unique identifier of the device.   |
| **`boardName`**         | <code>string</code>   | The name of the device board.          |
| **`bootloaderVersion`** | <code>string</code>   | The version of the bootloader.         |
| **`supportedABIs`**     | <code>string[]</code> | The list of supported ABIs.            |
| **`locales`**           | <code>string[]</code> | The list of locales used by the device |
| **`timezone`**          | <code>string</code>   | The timezone of the device             |


#### HardwareInfo

Represents hardware information of a device.

| Prop                | Type                                                                                                       | Description                                 |
| ------------------- | ---------------------------------------------------------------------------------------------------------- | ------------------------------------------- |
| **`modelID`**       | <code>string</code>                                                                                        | The model ID of the device.                 |
| **`modelCodeName`** | <code>string</code>                                                                                        | The code name of the device model.          |
| **`cpuModel`**      | <code>string</code>                                                                                        | The model of the CPU.                       |
| **`cpuCores`**      | <code>{ maxFreq: { freq: number; cores: number; }[]; minFreq: { freq: number; cores: number; }[]; }</code> | The number of cores and threads of the CPU. |
| **`totalSD`**       | <code>number</code>                                                                                        | The total size of the SD card in bytes.     |
| **`totalHDD`**      | <code>number</code>                                                                                        | The total size of the HDD in bytes.         |
| **`totalRAM`**      | <code>number</code>                                                                                        | The total size of the RAM in bytes.         |
| **`totalCores`**    | <code>number</code>                                                                                        | The total number of cores in the CPU.       |
| **`manufacturer`**  | <code>string</code>                                                                                        | The manufacturer of the device.             |
| **`features`**      | <code>Features[]</code>                                                                                    | The features supported by the device.       |


#### RuntimeInfo

Interface for runtime information.

| Prop          | Type                | Description                                  |
| ------------- | ------------------- | -------------------------------------------- |
| **`usedRAM`** | <code>number</code> | The amount of used RAM in bytes.             |
| **`usedHDD`** | <code>number</code> | The amount of used HDD in bytes.             |
| **`usedSD`**  | <code>number</code> | The amount of used SD card storage in bytes. |


#### PluginListenerHandle

| Prop         | Type                                      |
| ------------ | ----------------------------------------- |
| **`remove`** | <code>() =&gt; Promise&lt;void&gt;</code> |


### Type Aliases


#### SystemInformation

Represents a collection of system information, including both software and hardware information.

<code><a href="#softwareinfo">SoftwareInfo</a> & <a href="#hardwareinfo">HardwareInfo</a></code>


#### Features

Represents the available features that can be queried using the Capacitor System Info plugin.

<code>'bluetooth' | 'bluetoothLowEnergy' | 'microphone' | 'speaker' | 'nfc' | 'camera' | 'gamepad' | 'gps' | 'touchscreen' | 'wifi' | 'fingerprint' | 'face' | 'ethernet'</code>

</docgen-api>
