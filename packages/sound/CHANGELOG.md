# Changelog

All notable changes to this project will be documented in this file. See [commit-and-tag-version](https://github.com/absolute-version/commit-and-tag-version) for commit guidelines.

## [0.1.3](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-sound@0.1.2...capacitor-sound@0.1.3) (2026-12-19)


### Features

* **sound:** let start() take the interval between readings ([e6d7134](https://github.com/zAlweNy26/capacitor-plugins/commit/e6d7134fb7a9c52ff6bb85497c398401c27ad71f))


## [0.1.2](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-sound@0.1.1...capacitor-sound@0.1.2) (2026-12-18)


### Bug Fixes

* **ios:** name podspecs after the npm package ([dde57ed](https://github.com/zAlweNy26/capacitor-plugins/commit/dde57ed16e4b46f1a6a8fc9c47f924f537bb4838))
  Capacitor names each pod after the npm package (@danyalwe/capacitor-battery -> DanyalweCapacitorBattery), so CocoaPods could not find Battery.podspec etc.


## [0.1.1](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-sound@0.1.0...capacitor-sound@0.1.1) (2026-12-18)


### Bug Fixes

* **sound:** measure level in memory, write no audio file ([1f8503c](https://github.com/zAlweNy26/capacitor-plugins/commit/1f8503cb013d90167a614d4d32643915de53d7bd))
  Android: AudioRecord instead of MediaRecorder. iOS: AVAudioEngine tap instead of AVAudioRecorder. Public API unchanged.


## 0.1.0 (2026-12-18)


### Features

* **sound:** add sound meter plugin ([1e34001](https://github.com/zAlweNy26/capacitor-plugins/commit/1e34001be7a5f445e41d25aa1dda4f4fc3fd5c5a))
  Add @danyalwe/capacitor-sound with Android, iOS, and web implementations. The plugin checks/requests microphone permission, starts and stops monitoring, and emits soundLevel events every 250 ms with amplitude (0-32767) and decibels (20*log10(amplitude/2700)) using the legacy Sensorify sound meter formula.

  Include platform implementations, unit and web tests, API docs, permission setup notes, monorepo docs/sidebar entries, and release script.


# Changelog

All notable changes to this project will be documented in this file. See [commit-and-tag-version](https://github.com/absolute-version/commit-and-tag-version) for commit guidelines.
