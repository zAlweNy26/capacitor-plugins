# Capacitor Plugin - Connection

Get access to every info about the device connection and SIM cards!

Supported Android version: `24+`\
Supported iOS version: `Not supported`\
Supported Browsers: `All (network details limited to Chromium-based)`

## Install

```bash
npm install @danyalwe/capacitor-connection
npx cap sync
```

## Todos

- [ ] Add support for iOS

## Supported methods

| Name               | Android | iOS | Web |
| :----------------- | :------ | :-- | :-- |
| getInfos           | ✅      | ❌  | ✅  |
| checkPermissions   | ✅      | ❌  | ✅  |
| requestPermissions | ✅      | ❌  | ✅  |
| addListener        | ✅      | ❌  | ✅  |
| removeAllListeners | ✅      | ❌  | ✅  |

## Supported properties

| Property      | Android | iOS | Web |
| :------------ | :------ | :-- | :-- |
| **`sims`**    | ✅      | ❌  | ❌  |
| **`network`** | ❌      | ❌  | ✅  |

## API

<docgen-index>

* [Interfaces](#interfaces)
* [Type Aliases](#type-aliases)

</docgen-index>

<docgen-api>
<!--Update the source file JSDoc comments and rerun docgen to update the docs below-->

Represents the ConnectionPlugin interface.

### Interfaces


#### ConnectionListenerResult

| Prop          | Type                                                     | Description                                                  |
| ------------- | -------------------------------------------------------- | ------------------------------------------------------------ |
| **`sims`**    | <code>Array&lt;<a href="#simdata">SimData</a>&gt;</code> | SIM card information. Empty on platforms without SIM access. |
| **`network`** | <code><a href="#networkdata">NetworkData</a></code>      | Network connection information.                              |


#### SimData

| Prop        | Type                                          |
| ----------- | --------------------------------------------- |
| **`state`** | <code><a href="#simstate">SimState</a></code> |


#### NetworkData

| Prop                | Type                                                                        | Description                                        |
| ------------------- | --------------------------------------------------------------------------- | -------------------------------------------------- |
| **`online`**        | <code>boolean</code>                                                        | Whether the browser reports a network connection.  |
| **`type`**          | <code><a href="#connectiontype">ConnectionType</a></code>                   | The reported network connection type.              |
| **`effectiveType`** | <code><a href="#effectiveconnectiontype">EffectiveConnectionType</a></code> | The estimated effective connection type.           |
| **`downlink`**      | <code>number</code>                                                         | The estimated downstream bandwidth in Mbps.        |
| **`rtt`**           | <code>number</code>                                                         | The estimated round-trip time in milliseconds.     |
| **`saveData`**      | <code>boolean</code>                                                        | Whether the user has requested reduced data usage. |


#### PermissionStatus

| Prop                      | Type                                                        |
| ------------------------- | ----------------------------------------------------------- |
| **`connectionAboveOreo`** | <code><a href="#permissionstate">PermissionState</a></code> |
| **`connectionUnderOreo`** | <code><a href="#permissionstate">PermissionState</a></code> |


#### PluginListenerHandle

| Prop         | Type                      |
| ------------ | ------------------------- |
| **`remove`** | <code>() =&gt; any</code> |


### Type Aliases


#### SimState

<code>(typeof SimStates)[number]</code>


#### ConnectionType

Possible network connection types.

<code>'bluetooth' | 'cellular' | 'ethernet' | 'none' | 'wifi' | 'wimax' | 'other' | 'unknown'</code>


#### EffectiveConnectionType

Possible effective connection types, based on the observed network quality.

<code>'slow-2g' | '2g' | '3g' | '4g'</code>


#### PermissionState

<code>'prompt' | 'prompt-with-rationale' | 'granted' | 'denied'</code>

</docgen-api>
