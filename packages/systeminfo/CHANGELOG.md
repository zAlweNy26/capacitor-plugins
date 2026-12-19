# Changelog

All notable changes to this project will be documented in this file. See [commit-and-tag-version](https://github.com/absolute-version/commit-and-tag-version) for commit guidelines.

## [1.2.3](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-systeminfo@1.2.2...capacitor-systeminfo@1.2.3) (2026-12-19)


### Bug Fixes

* **android:** report the SD card only when a removable volume is mounted ([1d23831](https://github.com/zAlweNy26/capacitor-plugins/commit/1d238318a9ef35e79735f13ebd812d6208e809d5))


## [1.2.2](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-systeminfo@1.2.1...capacitor-systeminfo@1.2.2) (2026-12-18)


### Bug Fixes

* **ios:** name podspecs after the npm package ([dde57ed](https://github.com/zAlweNy26/capacitor-plugins/commit/dde57ed16e4b46f1a6a8fc9c47f924f537bb4838))
  Capacitor names each pod after the npm package (@danyalwe/capacitor-battery -> DanyalweCapacitorBattery), so CocoaPods could not find Battery.podspec etc.


## [1.2.1](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-systeminfo@1.2.0...capacitor-systeminfo@1.2.1) (2026-12-14)


### Bug Fixes

* resolve Android start/stop promises in battery and systeminfo plugins ([54f4417](https://github.com/zAlweNy26/capacitor-plugins/commit/54f44179fb44e3acf9d092426752fb998d1b0fea))
  Both plugins' Android start()/stop() never called call.resolve(), so the JS promises never settled and pages awaiting them stayed stuck at loading. The iOS implementations already resolve correctly.


## [1.2.0](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-systeminfo@1.1.0...capacitor-systeminfo@1.2.0) (2026-12-13)


### ⚠ BREAKING CHANGES

* **systeminfo:** requires Capacitor 9, iOS 16+ and Android 8+ (API 26).

### Features

* **systeminfo:** upgrade to Capacitor 9 and raise platform baselines ([87de61a](https://github.com/zAlweNy26/capacitor-plugins/commit/87de61ad0ebba7e336ddbb8a5eff73fb4afc83be))
  - require @capacitor/core 9 and update @capacitor/android, core and ios to ^9.0.0
  - target iOS 16 with the Capacitor 9 Swift package and drop Cordova
  - build with AGP 9.4.1, Gradle 9.8.2, compileSdk 37, minSdk 26 and Java 21
  - refresh AndroidX dependencies and ship consumer proguard rules
  - document Android 8+ and iOS 16+ support

## [1.1.0](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-systeminfo@1.0.2...capacitor-systeminfo@1.1.0) (2026-12-13)


### Features

* **systeminfo:** add iOS support ([5ea265c](https://github.com/zAlweNy26/capacitor-plugins/commit/5ea265caed1175b56fedba15a87c46835223b998))
  Implement the systeminfo plugin on iOS:
  - report software information (OS version, brand, locales, timezone, device
    identifier) and hardware information (model, CPU cores, RAM, storage)
  - derive feature availability from public framework checks
  - emit runtimeChange events with used RAM, HDD, and SD values
  - document unsupported fields and required Info.plist usage descriptions

* **systeminfo:** add web runtime monitoring and system info ([658bbfc](https://github.com/zAlweNy26/capacitor-plugins/commit/658bbfc22ddf9e428685b5e9496b9d0dd6fcadf8))
  - collect user-agent client hints, Android SDK data, storage, memory, and features
  - poll runtime storage usage and JS heap size while skipping overlapping polls
  - validate numeric values and tolerate missing browser APIs
  - add web tests for UA/platform fallbacks, runtime polling, and teardown
  - document Chromium-only fields and Safari/Firefox fallbacks

## [1.0.2](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-systeminfo@1.0.1...capacitor-systeminfo@1.0.2) (2026-12-12)


### Features

* add connection plugin ([#1](https://github.com/zAlweNy26/capacitor-plugins/issues/1)) ([3a61204](https://github.com/zAlweNy26/capacitor-plugins/commit/3a61204043b427757342622f4c5a7d6a74fc51de))
  - return SIM data from getInfos and map states to definition strings
  - resolve requestPermissions and add Android permissions
  - stub iOS methods with empty data, fix podspec name
  - rewrite README and fix docgen type resolution
  - expose optional network data from getInfos and connectionChange on web
  - resolve web permission methods as granted
  - document browser support and add web tests
  - populate Android network info with nested wifi, cellular, link and traffic details
  - add API 24-28 telephony fallback for operator code and roaming
  - support downlinkMax and all browser network signals on web
  - document new fields and extend web tests
  - add Connection section with getInfos, permissions and change listener
  - register the connection plugin in the Android project via cap sync
  - align method names, data types and permission handles across battery, sensors, systeminfo and connection
  - add start/stop to connection and drop custom permission overrides
  - use a single sensors permission key and no-arg requestPermissions
  - implement uniform iOS stubs and update iOS tests
  - update docs and playground usage

## 1.0.1 (2026-07-09)

### ⚠ BREAKING CHANGES

* upgraded to Capacitor v8 (peer dependency bumped to `@capacitor/core >=8.0.0`)

### Code Refactoring

* migrated to a Bun workspace monorepo (build, lint, and test now run from the repo root via tsdown, ESLint flat config, and vitest)
