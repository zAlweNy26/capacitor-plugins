# Changelog

All notable changes to this project will be documented in this file. See [commit-and-tag-version](https://github.com/absolute-version/commit-and-tag-version) for commit guidelines.

## [1.2.2](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-sensors@1.2.1...capacitor-sensors@1.2.2) (2026-12-18)


### Bug Fixes

* **ios:** name podspecs after the npm package ([dde57ed](https://github.com/zAlweNy26/capacitor-plugins/commit/dde57ed16e4b46f1a6a8fc9c47f924f537bb4838))
  Capacitor names each pod after the npm package (@danyalwe/capacitor-battery -> DanyalweCapacitorBattery), so CocoaPods could not find Battery.podspec etc.


## [1.2.1](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-sensors@1.2.0...capacitor-sensors@1.2.1) (2026-12-14)


### Bug Fixes

* **sensors:** check and request permissions per sensor type ([42b75bc](https://github.com/zAlweNy26/capacitor-plugins/commit/42b75bccb876ab3dadd646a454cae3da50014725))
  The Android plugin combined BODY_SENSORS and ACTIVITY_RECOGNITION under a single permission alias, so Capacitor reported denied unless both were granted. Devices without a heart-rate sensor cannot grant BODY_SENSORS, blocking every sensor including those that need no permission.

  Split the aliases, accept an optional sensor type in checkPermissions() and requestPermissions(), request only the permission relevant to heart-rate and step sensors, and report granted immediately for sensors that need none. The web implementation queries only the permissions needed for the requested sensor type.


## [1.2.0](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-sensors@1.1.0...capacitor-sensors@1.2.0) (2026-12-13)


### ⚠ BREAKING CHANGES

* **sensors:** requires Capacitor 9, iOS 16+ and Android 8+ (API 26).

### Features

* **sensors:** upgrade to Capacitor 9 and raise platform baselines ([d7fecfc](https://github.com/zAlweNy26/capacitor-plugins/commit/d7fecfc196c5aee26e4f103cc546c5312c9d63a2))
  - require @capacitor/core 9 and update @capacitor/android, core and ios to ^9.0.0
  - target iOS 16 with the Capacitor 9 Swift package and drop Cordova
  - build with AGP 9.4.1, Gradle 9.8.2, compileSdk 37, minSdk 26 and Java 21
  - refresh AndroidX dependencies and ship consumer proguard rules
  - document Android 8+ and iOS 16+ support

## [1.1.0](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-sensors@1.0.3...capacitor-sensors@1.1.0) (2026-12-13)


### Features

* **sensors:** add cross-browser sensor fallbacks and permissions ([e235af3](https://github.com/zAlweNy26/capacitor-plugins/commit/e235af3fa5f4c5d3bc696f586ed2e0fce8b299c2))
  - support Generic Sensor API constructors and devicemotion/deviceorientation fallbacks
  - derive motion, significant-motion, stationary, and step sensors from accelerometer data
  - request iOS motion/orientation permissions and stop sensors on browser errors
  - fall back from absolute to relative orientation for rotation vectors
  - add web tests for generic and fallback readings, throttling, permissions, and teardown
  - document browser support, Chromium flags, permissions, and web limitations

* **sensors:** add iOS support ([cda2cdd](https://github.com/zAlweNy26/capacitor-plugins/commit/cda2cddd2493b8b7f744ac51fd03b14f00eb2282))
  Implement the sensors plugin on iOS using CoreMotion and related frameworks:
  - support accelerometer, gravity, linear acceleration, gyroscope, magnetometer,
    rotation vectors, orientation, pressure, pedometer, motion activity, and
    proximity sensors
  - map sensor delays to update intervals and emit nanosecond timestamps
  - expose availability, permission status, and per-sensor start/stop control
  - reject sensors without a public iOS API with descriptive errors
  - document NSMotionUsageDescription and platform-specific behavior

## [1.0.3](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-sensors@1.0.2...capacitor-sensors@1.0.3) (2026-12-12)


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

## 1.0.2 (2026-07-09)

### ⚠ BREAKING CHANGES

* upgraded to Capacitor v8 (peer dependency bumped to `@capacitor/core >=8.0.0`)

### Code Refactoring

* migrated to a Bun workspace monorepo (build, lint, and test now run from the repo root via tsdown, ESLint flat config, and vitest)
