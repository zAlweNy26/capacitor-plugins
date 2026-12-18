# Changelog

All notable changes to this project will be documented in this file. See [commit-and-tag-version](https://github.com/absolute-version/commit-and-tag-version) for commit guidelines.

## [1.2.2](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-connection@1.2.1...capacitor-connection@1.2.2) (2026-12-18)


### Bug Fixes

* **ios:** name podspecs after the npm package ([dde57ed](https://github.com/zAlweNy26/capacitor-plugins/commit/dde57ed16e4b46f1a6a8fc9c47f924f537bb4838))
  Capacitor names each pod after the npm package (@danyalwe/capacitor-battery -> DanyalweCapacitorBattery), so CocoaPods could not find Battery.podspec etc.


## [1.2.1](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-connection@1.2.0...capacitor-connection@1.2.1) (2026-12-18)


### Bug Fixes

* **connection:** drop READ_PHONE_STATE permission ([ad56d1e](https://github.com/zAlweNy26/capacitor-plugins/commit/ad56d1e8e3b0aaf6e97392eb32cad8bd6332eaf7))
  Removed from the plugin's permission group and manifest. Per-SIM details that need it are left out unless the app requests it.


## [1.2.0](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-connection@1.1.0...capacitor-connection@1.2.0) (2026-12-13)


### ⚠ BREAKING CHANGES

* **connection:** requires Capacitor 9, iOS 16+ and Android 8+ (API 26).

### Features

* **connection:** upgrade to Capacitor 9 and raise platform baselines ([b58adcc](https://github.com/zAlweNy26/capacitor-plugins/commit/b58adcc723230a91cd3b1e77ee30a078207e00a0))
  - require @capacitor/core 9 and update @capacitor/android, core and ios to ^9.0.0
  - target iOS 16 with the Capacitor 9 Swift package and drop Cordova
  - build with AGP 9.4.1, Gradle 9.8.2, compileSdk 37, minSdk 26 and Java 21
  - refresh AndroidX dependencies and ship consumer proguard rules
  - document Android 8+ and iOS 16+ support

## [1.1.0](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-connection@1.0.0...capacitor-connection@1.1.0) (2026-12-13)


### ⚠ BREAKING CHANGES

* **connection:** web consumers must no longer rely on NetworkData.effectiveType, NetworkData.downlinkMax, or NetworkData.rtt.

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

* **connection:** add iOS support ([d6d154d](https://github.com/zAlweNy26/capacitor-plugins/commit/d6d154deb49ba6b486675e1b6432b3adcfc875de))
  Implement the connection plugin on iOS:
  - monitor network reachability with NWPathMonitor and expose connection type,
    metered, and data-saver state
  - report cellular generation, carriers, and SIM slots via CoreTelephony
  - collect interface addresses, MTU, and traffic counters via getifaddrs
  - emit connectionChange events and document unsupported network details

* **connection:** expose validated network info across browsers ([3cc3071](https://github.com/zAlweNy26/capacitor-plugins/commit/3cc3071eb7a5bd536510fddcea04e8d29ae4dab1))
  - validate connection and effective connection types with safe fallbacks
  - omit invalid or non-finite downlink, downlinkMax, and rtt metrics
  - track online/offline and connection change events with clean teardown
  - add web tests for mappings, invalid values, listener lifecycle, and permissions
  - document Baseline behavior and Chromium-only network details

* **connection:** remove network fields unavailable on Android ([6d39072](https://github.com/zAlweNy26/capacitor-plugins/commit/6d39072ebae0702896d22bd00f128ae670b65205))
  Drop effectiveType, downlinkMax, and rtt from NetworkData in the TypeScript contract, web implementation, iOS implementation, tests, and README. Android never exposed these values, so keeping them added API surface that only some platforms could fill.

## 1.0.0 (2026-07-09)

### ⚠ BREAKING CHANGES

* upgraded to Capacitor v8 (peer dependency bumped to `@capacitor/core >=8.0.0`)

### Code Refactoring

* migrated to a Bun workspace monorepo (build, lint, and test now run from the repo root via tsdown, ESLint flat config, and vitest)
