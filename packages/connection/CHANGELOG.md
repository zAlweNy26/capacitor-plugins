# Changelog

All notable changes to this project will be documented in this file. See [commit-and-tag-version](https://github.com/absolute-version/commit-and-tag-version) for commit guidelines.

## [1.2.0](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-connection@1.1.0...capacitor-connection@1.2.0) (2026-12-13)


### ⚠ BREAKING CHANGES

* **connection:** requires Capacitor 9, iOS 16+ and Android 8+ (API 26).

### Features

* **connection:** upgrade to Capacitor 9 and raise platform baselines ([b58adcc](https://github.com/zAlweNy26/capacitor-plugins/commit/b58adcc723230a91cd3b1e77ee30a078207e00a0))

## [1.1.0](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-connection@1.0.0...capacitor-connection@1.1.0) (2026-12-13)


### ⚠ BREAKING CHANGES

* **connection:** web consumers must no longer rely on NetworkData.effectiveType, NetworkData.downlinkMax, or NetworkData.rtt.

### Features

* **connection:** add iOS support ([d6d154d](https://github.com/zAlweNy26/capacitor-plugins/commit/d6d154deb49ba6b486675e1b6432b3adcfc875de))
* **connection:** expose validated network info across browsers ([3cc3071](https://github.com/zAlweNy26/capacitor-plugins/commit/3cc3071eb7a5bd536510fddcea04e8d29ae4dab1))
* **connection:** remove network fields unavailable on Android ([6d39072](https://github.com/zAlweNy26/capacitor-plugins/commit/6d39072ebae0702896d22bd00f128ae670b65205))

## 1.0.0 (2026-07-09)

### ⚠ BREAKING CHANGES

* upgraded to Capacitor v8 (peer dependency bumped to `@capacitor/core >=8.0.0`)

### Code Refactoring

* migrated to a Bun workspace monorepo (build, lint, and test now run from the repo root via tsdown, ESLint flat config, and vitest)
