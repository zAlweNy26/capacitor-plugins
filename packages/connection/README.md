# Capacitor Plugin - Connection

Get access to every info about the device connection and SIM cards!

Supported Android version: `24+`\
Supported iOS version: `15.0+ (partial support)`\
Supported Browsers: `All browsers (network details in Chromium-based only; Network Information API is not Baseline)`

## Install

```bash
npm install @danyalwe/capacitor-connection
npx cap sync
```

## Supported methods

| Name               | Android | iOS | Web |
| :----------------- | :------ | :-- | :-- |
| getInfos           | ✅      | ✅  | ✅  |
| start              | ✅      | ✅  | ✅  |
| stop               | ✅      | ✅  | ✅  |
| checkPermissions   | ✅      | ✅  | ✅  |
| requestPermissions | ✅      | ✅  | ✅  |
| addListener        | ✅      | ✅  | ✅  |
| removeAllListeners | ✅      | ✅  | ✅  |

## Supported properties

| Property      | Android | iOS | Web |
| :------------ | :------ | :-- | :-- |
| **`sims`**    | ✅      | ⚠️  | ❌  |
| **`network`** | ✅      | ⚠️  | ✅  |

### `SimData` fields

| Field           | Android | iOS | Web |
| :-------------- | :------ | :-- | :-- |
| **`state`**     | ✅      | ⚠️  | ❌  |
| **`slotIndex`** | ✅      | ⚠️  | ❌  |
| **`carrierName`** | ✅    | ⚠️  | ❌  |
| **`operatorCode`** | ✅   | ⚠️  | ❌  |
| **`countryIso`** | ✅     | ⚠️  | ❌  |
| **`roaming`**   | ✅      | ❌  | ❌  |
| **`signalLevel`** | ✅    | ❌  | ❌  |

### `NetworkData` fields

| Field               | Android | iOS | Web |
| :------------------ | :------ | :-- | :-- |
| **`online`**        | ✅      | ✅  | ✅  |
| **`type`**          | ✅      | ✅  | ✅  |
| **`effectiveType`** | ❌      | ⚠️  | ⚠️  |
| **`downlink`**      | ✅      | ❌  | ⚠️  |
| **`downlinkMax`**   | ❌      | ❌  | ⚠️  |
| **`upstream`**      | ✅      | ❌  | ❌  |
| **`rtt`**           | ❌      | ❌  | ⚠️  |
| **`saveData`**      | ✅      | ✅  | ⚠️  |
| **`validated`**     | ✅      | ✅  | ❌  |
| **`metered`**       | ✅      | ✅  | ⚠️  |
| **`roaming`**       | ✅      | ❌  | ❌  |
| **`airplaneMode`**  | ✅      | ❌  | ❌  |
| **`captivePortal`** | ✅      | ❌  | ❌  |
| **`wifi`**          | ✅      | ❌  | ❌  |
| **`cellular`**      | ✅      | ⚠️  | ❌  |
| **`link`**          | ✅      | ⚠️  | ❌  |
| **`traffic`**       | ✅      | ⚠️  | ❌  |

⚠️: Limited or approximate value; see the platform notes.

## iOS notes

- Uses only public iOS 15+ APIs: `NWPathMonitor` (Network framework), `CTTelephonyNetworkInfo` (CoreTelephony) and `getifaddrs`/`if_data` (Darwin). No private APIs or entitlements are required, and no `Info.plist` keys are needed.
- `network.online` and `network.validated` are `path.status == .satisfied`; the two fields are intentionally identical because iOS exposes no separate internet validation result.
- `network.type` maps the active `NWInterface` type: `wifi`, `cellular`, `wiredEthernet` → `ethernet`, everything else → `other`, and `none` when the path is not satisfied. VPN tunnels are not distinguishable publicly and may be reported as `other`.
- `network.metered` is `path.isExpensive` (cellular or personal hotspot) and `network.saveData` is `path.isConstrained` (Low Data Mode).
- `network.effectiveType` is derived from the cellular radio generation: `2g` → `2g`, `3g` → `3g`, `4g`/`5g` → `4g`. It is omitted when no radio technology is reported.
- `network.cellular` reports `generation` plus the active service's home carrier `operatorName`, `operatorCode` and `countryIso`. Signal strength is not exposed by public CoreTelephony APIs and is omitted.
- `sims` comes from `CTTelephonyNetworkInfo` (`serviceSubscriberCellularProviders` joined with `serviceCurrentRadioAccessTechnology`). `state` is `READY` when a radio technology or carrier is known and `UNKNOWN` otherwise; iOS exposes no finer SIM state publicly.
- `sims[].slotIndex` is the position of the service identifier after sorting, because iOS does not expose the physical SIM slot index publicly. `roaming` and `signalLevel` are unavailable and omitted.
- `CTCarrier` is deprecated as of iOS 16 with no replacement, and iOS 16.4+ returns static placeholders (`--`, `65535`). The carrier properties are not read on iOS 16.4+ (the service identifiers are still used to report SIM slots), and placeholder values are filtered out on the systems where they are read, so `carrierName`, `operatorCode` and `countryIso` are only reported when real values are available.
- `network.link` is built from `getifaddrs`: `interfaceName` (heuristic: `pdp_ip*` for cellular, `en0` for Wi-Fi, other `en*` for wired Ethernet, `utun*`/`ipsec*`/`ppp*` for `other` paths), `ipAddresses` (IPv4 and IPv6, including link-local addresses) and `mtu`. `dnsServers`, `domains` and `proxy` require APIs that are not tied to this list and are omitted. `link` is omitted while offline.
- `network.traffic` sums the 32-bit `if_data` counters of all interfaces except loopback and widens them to 64-bit. Because the kernel counters are 32-bit, they wrap at 4 GiB since boot, so the totals are a lower bound on long-running devices. `mobileRxBytes`/`mobileTxBytes` are the subtotal of `pdp_ip*` interfaces.
- Wi-Fi details (`wifi`) are omitted: SSID/BSSID require the Access Wi-Fi Information entitlement and the other fields have no public iOS API.
- `airplaneMode`, `captivePortal`, `roaming`, `downlink`, `downlinkMax`, `upstream` and `rtt` have no public iOS API and are omitted.
- `start()` observes `CTServiceRadioAccessTechnologyDidChange` and emits a full `ConnectionData` on every `NWPathMonitor` path change and radio-technology change, starting with an initial reading, with `retainUntilConsumed`. The path monitor starts when the plugin loads, and `getInfos()` is served from the last known path cache populated by that monitor (before the first update it falls back to the monitor's `currentPath`), so `getInfos()` returns path data without calling `start()` and never restarts monitoring after `stop()`. `stop()` cancels the monitor and removes the observer but keeps the last known path for later `getInfos()` calls; `removeAllListeners()` also stops monitoring.
- Permission methods always report `granted`; reading connection information requires no runtime permission on iOS.

## Web notes

- `sims` is always empty: browsers do not expose SIM information.
- `network.type` is reported as `none` when offline and `unknown` when the Network Information API is unavailable.
- The Network Information API is Chromium-only and is not Baseline; Firefox and Safari do not expose it. `online`/`offline` events and `navigator.onLine` are Baseline Widely Available. `effectiveType`, `downlink`, `downlinkMax`, `rtt` and `saveData` are included only when the browser exposes valid values.
- Unrecognized connection types fall back to `unknown`, and invalid or non-finite metric values are omitted.
- `online` follows `navigator.onLine`; it does not guarantee internet access.
- `metered` is approximated as `saveData === true` or a cellular connection.
- `validated` and `captivePortal` are not implemented because they require an active network probe. `upstream`, `roaming`, `airplaneMode`, `wifi`, `cellular`, `link` and `traffic` are not exposed by browser APIs.
- Permission methods always report `granted`; no browser permission is required.

## API

<docgen-index>

* [Interfaces](#interfaces)
* [Type Aliases](#type-aliases)

</docgen-index>

<docgen-api>
<!--Update the source file JSDoc comments and rerun docgen to update the docs below-->

Represents the ConnectionPlugin interface.

### Interfaces


#### ConnectionData

| Prop          | Type                                                     | Description                                                  |
| ------------- | -------------------------------------------------------- | ------------------------------------------------------------ |
| **`sims`**    | <code>Array&lt;<a href="#simdata">SimData</a>&gt;</code> | SIM card information. Empty on platforms without SIM access. |
| **`network`** | <code><a href="#networkdata">NetworkData</a></code>      | Network connection information.                              |


#### SimData

| Prop               | Type                                          | Description                                          |
| ------------------ | --------------------------------------------- | ---------------------------------------------------- |
| **`state`**        | <code><a href="#simstate">SimState</a></code> | The current state of the SIM card.                   |
| **`slotIndex`**    | <code>number</code>                           | The slot index of the SIM card.                      |
| **`carrierName`**  | <code>string</code>                           | The carrier name of the SIM card.                    |
| **`operatorCode`** | <code>string</code>                           | The MCC/MNC operator code of the SIM card.           |
| **`countryIso`**   | <code>string</code>                           | The ISO country code of the SIM card.                |
| **`roaming`**      | <code>boolean</code>                          | Whether the SIM card is roaming.                     |
| **`signalLevel`**  | <code>number</code>                           | The signal level from 0 to 4 of the active data SIM. |


#### NetworkData

| Prop                | Type                                                                        | Description                                                  |
| ------------------- | --------------------------------------------------------------------------- | ------------------------------------------------------------ |
| **`online`**        | <code>boolean</code>                                                        | Whether the device has a validated internet connection.      |
| **`type`**          | <code><a href="#connectiontype">ConnectionType</a></code>                   | The reported network connection type.                        |
| **`effectiveType`** | <code><a href="#effectiveconnectiontype">EffectiveConnectionType</a></code> | The estimated effective connection type (web only).          |
| **`downlink`**      | <code>number</code>                                                         | The estimated downstream bandwidth in Mbps.                  |
| **`downlinkMax`**   | <code>number</code>                                                         | The estimated maximum downlink bandwidth in Mbps (web only). |
| **`upstream`**      | <code>number</code>                                                         | The estimated upstream bandwidth in Mbps.                    |
| **`rtt`**           | <code>number</code>                                                         | The estimated round-trip time in milliseconds (web only).    |
| **`saveData`**      | <code>boolean</code>                                                        | Whether the user has requested reduced data usage.           |
| **`validated`**     | <code>boolean</code>                                                        | Whether the connection was validated by the system.          |
| **`metered`**       | <code>boolean</code>                                                        | Whether the connection is metered.                           |
| **`roaming`**       | <code>boolean</code>                                                        | Whether the connection is roaming.                           |
| **`airplaneMode`**  | <code>boolean</code>                                                        | Whether airplane mode is enabled.                            |
| **`captivePortal`** | <code>boolean</code>                                                        | Whether the network is behind a captive portal.              |
| **`wifi`**          | <code><a href="#wifidata">WifiData</a></code>                               | Wi-Fi specific information, when connected over Wi-Fi.       |
| **`cellular`**      | <code><a href="#cellulardata">CellularData</a></code>                       | Cellular specific information, when available.               |
| **`link`**          | <code><a href="#linkdata">LinkData</a></code>                               | Link level information of the active network.                |
| **`traffic`**       | <code><a href="#trafficdata">TrafficData</a></code>                         | Traffic counters since boot.                                 |


#### WifiData

| Prop               | Type                                                          | Description                               |
| ------------------ | ------------------------------------------------------------- | ----------------------------------------- |
| **`ssid`**         | <code>string</code>                                           | The SSID of the connected Wi-Fi network.  |
| **`bssid`**        | <code>string</code>                                           | The BSSID of the connected Wi-Fi network. |
| **`rssi`**         | <code>number</code>                                           | The received signal strength in dBm.      |
| **`signalLevel`**  | <code>number</code>                                           | The signal level from 0 to 4.             |
| **`frequency`**    | <code>number</code>                                           | The frequency in MHz.                     |
| **`linkSpeed`**    | <code>number</code>                                           | The link speed in Mbps.                   |
| **`standard`**     | <code><a href="#wifistandard">WifiStandard</a></code>         | The Wi-Fi standard of the connection.     |
| **`securityType`** | <code><a href="#wifisecuritytype">WifiSecurityType</a></code> | The security type of the connection.      |
| **`hidden`**       | <code>boolean</code>                                          | Whether the network is hidden.            |


#### CellularData

| Prop               | Type                                                              | Description                                       |
| ------------------ | ----------------------------------------------------------------- | ------------------------------------------------- |
| **`signalLevel`**  | <code>number</code>                                               | The signal level from 0 to 4.                     |
| **`signalDbm`**    | <code>number</code>                                               | The signal strength in dBm.                       |
| **`generation`**   | <code><a href="#cellulargeneration">CellularGeneration</a></code> | The radio generation of the data connection.      |
| **`operatorName`** | <code>string</code>                                               | The name of the serving network operator.         |
| **`operatorCode`** | <code>string</code>                                               | The MCC/MNC code of the serving network operator. |
| **`countryIso`**   | <code>string</code>                                               | The ISO country code of the serving network.      |


#### LinkData

| Prop                | Type                             | Description                                      |
| ------------------- | -------------------------------- | ------------------------------------------------ |
| **`ipAddresses`**   | <code>Array&lt;string&gt;</code> | The IP addresses assigned to the active network. |
| **`interfaceName`** | <code>string</code>              | The name of the network interface.               |
| **`dnsServers`**    | <code>Array&lt;string&gt;</code> | The DNS servers of the active network.           |
| **`domains`**       | <code>Array&lt;string&gt;</code> | The search domains of the active network.        |
| **`mtu`**           | <code>number</code>              | The maximum transmission unit in bytes.          |
| **`proxy`**         | <code>string</code>              | The HTTP proxy in host:port form.                |


#### TrafficData

| Prop                | Type                | Description                              |
| ------------------- | ------------------- | ---------------------------------------- |
| **`rxBytes`**       | <code>number</code> | The total bytes received since boot.     |
| **`txBytes`**       | <code>number</code> | The total bytes transmitted since boot.  |
| **`mobileRxBytes`** | <code>number</code> | The mobile bytes received since boot.    |
| **`mobileTxBytes`** | <code>number</code> | The mobile bytes transmitted since boot. |


#### PermissionStatus

| Prop             | Type                                                        |
| ---------------- | ----------------------------------------------------------- |
| **`connection`** | <code><a href="#permissionstate">PermissionState</a></code> |


#### PluginListenerHandle

| Prop         | Type                      |
| ------------ | ------------------------- |
| **`remove`** | <code>() =&gt; any</code> |


### Type Aliases


#### SimState

<code>(typeof SimStates)[number]</code>


#### ConnectionType

Possible network connection types.

<code>'bluetooth' | 'cellular' | 'ethernet' | 'none' | 'vpn' | 'wifi' | 'wimax' | 'other' | 'unknown'</code>


#### EffectiveConnectionType

Possible effective connection types, based on the observed network quality.

<code>'slow-2g' | '2g' | '3g' | '4g'</code>


#### WifiStandard

Possible Wi-Fi standards.

<code>'legacy' | 'wifi4' | 'wifi5' | 'wifi6' | 'wifi60ghz' | 'wifi7' | 'unknown'</code>


#### WifiSecurityType

Possible Wi-Fi security types.

<code>'open' | 'wep' | 'psk' | 'eap' | 'sae' | 'owe' | 'wapi_psk' | 'wapi_cert' | 'eap_wpa3_enterprise' | 'eap_wpa3_enterprise_192' | 'other'</code>


#### CellularGeneration

Possible cellular generations.

<code>'2g' | '3g' | '4g' | '5g' | 'unknown'</code>


#### PermissionState

<code>'prompt' | 'prompt-with-rationale' | 'granted' | 'denied'</code>

</docgen-api>
