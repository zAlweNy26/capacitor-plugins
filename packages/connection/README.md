# Capacitor Plugin - Connection

Get access to every info about the device connection and SIM cards!

Supported Android version: `24+`\
Supported iOS version: `Not supported`\
Supported Browsers: `Not supported`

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
| getInfos           | ✅      | ❌  | ❌  |
| checkPermissions   | ✅      | ❌  | ❌  |
| requestPermissions | ✅      | ❌  | ❌  |
| addListener        | ✅      | ❌  | ❌  |
| removeAllListeners | ✅      | ❌  | ❌  |

## Supported properties

| Property   | Android | iOS | Web |
| :--------- | :------ | :-- | :-- |
| **`sims`** | ✅      | ❌  | ❌  |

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

| Prop       | Type                                                     |
| ---------- | -------------------------------------------------------- |
| **`sims`** | <code>Array&lt;<a href="#simdata">SimData</a>&gt;</code> |


#### SimData

| Prop        | Type                                          |
| ----------- | --------------------------------------------- |
| **`state`** | <code><a href="#simstate">SimState</a></code> |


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


#### PermissionState

<code>'prompt' | 'prompt-with-rationale' | 'granted' | 'denied'</code>

</docgen-api>
