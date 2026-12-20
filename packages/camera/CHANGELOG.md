# Changelog

All notable changes to this project will be documented in this file. See [commit-and-tag-version](https://github.com/absolute-version/commit-and-tag-version) for commit guidelines.

## [0.1.2](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-camera@0.1.1...capacitor-camera@0.1.2) (2026-12-20)


### Features

* **camera:** add setTorch to switch a camera torch on and off ([9c1c070](https://github.com/zAlweNy26/capacitor-plugins/commit/9c1c070005966f2fbd8af6d59a5d958ef3339197))
  Android uses CameraManager.setTorchMode, iOS the AVCaptureDevice torch
  mode at full level. Rejects with unavailable when there is no usable
  torch and failed when the device refuses. Web rejects as unimplemented.


## [0.1.1](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-camera@0.1.0...capacitor-camera@0.1.1) (2026-12-18)


### Bug Fixes

* **ios:** name podspecs after the npm package ([dde57ed](https://github.com/zAlweNy26/capacitor-plugins/commit/dde57ed16e4b46f1a6a8fc9c47f924f537bb4838))
  Capacitor names each pod after the npm package (@danyalwe/capacitor-battery -> DanyalweCapacitorBattery), so CocoaPods could not find Battery.podspec etc.


## 0.1.0 (2026-12-18)


### Features

* **camera:** add camera info plugin ([59cce55](https://github.com/zAlweNy26/capacitor-plugins/commit/59cce55a376d85d184a386411e12549c27fbc614))
  Add @danyalwe/capacitor-camera with Android, iOS, and web implementations for camera resolutions, features, and sensor metadata, plus tests, docs, and playground support.


## 0.1.0

- Initial release.
