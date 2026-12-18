# Changelog

All notable changes to this project will be documented in this file. See [commit-and-tag-version](https://github.com/absolute-version/commit-and-tag-version) for commit guidelines.

## [1.2.3](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-battery@1.2.2...capacitor-battery@1.2.3) (2026-12-18)


### Bug Fixes

* **ios:** name podspecs after the npm package ([dde57ed](https://github.com/zAlweNy26/capacitor-plugins/commit/dde57ed16e4b46f1a6a8fc9c47f924f537bb4838))
  Capacitor names each pod after the npm package (@danyalwe/capacitor-battery -> DanyalweCapacitorBattery), so CocoaPods could not find Battery.podspec etc.


## [1.2.2](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-battery@1.2.1...capacitor-battery@1.2.2) (2026-12-18)


### Bug Fixes

* **battery:** make Android charge times and units reliable ([1a523c0](https://github.com/zAlweNy26/capacitor-plugins/commit/1a523c061c3175b87a0d9e188e129ea111db5c15))
  - estimate Android charging and discharging times from absolute current using capacity resolved from sysfs, PowerProfile, or charge counter fallback
  - report voltage in volts and amperage in amps following the Android current sign convention (positive charging, negative discharging)
  - update Android notes and add unit tests for estimation, capacity parsing, and current normalization


## [1.2.1](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-battery@1.2.0...capacitor-battery@1.2.1) (2026-12-14)


### Bug Fixes

* resolve Android start/stop promises in battery and systeminfo plugins ([54f4417](https://github.com/zAlweNy26/capacitor-plugins/commit/54f44179fb44e3acf9d092426752fb998d1b0fea))
  Both plugins' Android start()/stop() never called call.resolve(), so the JS promises never settled and pages awaiting them stayed stuck at loading. The iOS implementations already resolve correctly.


## [1.2.0](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-battery@1.1.0...capacitor-battery@1.2.0) (2026-12-13)


### ⚠ BREAKING CHANGES

* **battery:** requires Capacitor 9, iOS 16+ and Android 8+ (API 26).

### Features

* **battery:** upgrade to Capacitor 9 and raise platform baselines ([ba1fac6](https://github.com/zAlweNy26/capacitor-plugins/commit/ba1fac6d3c3a0086cffa54ba23f868880318f2b7))
  - require @capacitor/core 9 and update @capacitor/android, core and ios to ^9.0.0
  - target iOS 16 with the Capacitor 9 Swift package and drop Cordova
  - build with AGP 9.4.1, Gradle 9.8.2, compileSdk 37, minSdk 26 and Java 21
  - refresh AndroidX dependencies and ship consumer proguard rules
  - document Android 8+ and iOS 16+ support

## [1.1.0](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-battery@1.0.1...capacitor-battery@1.1.0) (2026-12-13)


### Features

* **battery:** add iOS support ([f2799ba](https://github.com/zAlweNy26/capacitor-plugins/commit/f2799baabd1609fa17f31bac09f1bab96ca1a8a7))
  Implement the battery plugin on iOS using UIDevice battery monitoring:
  - report total capacity, technology, and battery presence from getInfos
  - emit batteryChange events with level, charging state, status, and charge mode
  - start and stop monitoring, and clean up on removeAllListeners
  - document fields that have no public iOS API

* **battery:** add web battery data and resilient event handling ([d86d2c9](https://github.com/zAlweNy26/capacitor-plugins/commit/d86d2c966fc108588585a5d2b2be71a9bb5e78d8))
  - add missing web getInfos and status/isCharging/chargingTime mappings
  - clamp level, normalize times, and derive FULL/CHARGING/DISCHARGING
  - notify batteryChange with AbortSignal listeners and explicit cleanup
  - add web tests for unsupported APIs, conversions, events, and teardown
  - document the Chromium-only Battery Status API and unavailable behavior

## [1.0.1](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-battery@1.0.0...capacitor-battery@1.0.1) (2026-12-12)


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

## 1.0.0 (2026-07-09)

### ⚠ BREAKING CHANGES

* upgraded to Capacitor v8 (peer dependency bumped to `@capacitor/core >=8.0.0`)

### Code Refactoring

* migrated to a Bun workspace monorepo (build, lint, and test now run from the repo root via tsdown, ESLint flat config, and vitest)
