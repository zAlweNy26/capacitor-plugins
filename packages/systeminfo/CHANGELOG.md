# Changelog

All notable changes to this project will be documented in this file. See [commit-and-tag-version](https://github.com/absolute-version/commit-and-tag-version) for commit guidelines.

## [1.2.0](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-systeminfo@1.1.0...capacitor-systeminfo@1.2.0) (2026-12-13)


### ⚠ BREAKING CHANGES

* **systeminfo:** requires Capacitor 9, iOS 16+ and Android 8+ (API 26).

### Features

* **systeminfo:** upgrade to Capacitor 9 and raise platform baselines ([87de61a](https://github.com/zAlweNy26/capacitor-plugins/commit/87de61ad0ebba7e336ddbb8a5eff73fb4afc83be))

## [1.1.0](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-systeminfo@1.0.2...capacitor-systeminfo@1.1.0) (2026-12-13)


### Features

* **systeminfo:** add iOS support ([5ea265c](https://github.com/zAlweNy26/capacitor-plugins/commit/5ea265caed1175b56fedba15a87c46835223b998))
* **systeminfo:** add web runtime monitoring and system info ([658bbfc](https://github.com/zAlweNy26/capacitor-plugins/commit/658bbfc22ddf9e428685b5e9496b9d0dd6fcadf8))

## [1.0.2](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-systeminfo@1.0.1...capacitor-systeminfo@1.0.2) (2026-12-12)


### Features

* add connection plugin ([#1](https://github.com/zAlweNy26/capacitor-plugins/issues/1)) ([3a61204](https://github.com/zAlweNy26/capacitor-plugins/commit/3a61204043b427757342622f4c5a7d6a74fc51de))

## 1.0.1 (2026-07-09)

### ⚠ BREAKING CHANGES

* upgraded to Capacitor v8 (peer dependency bumped to `@capacitor/core >=8.0.0`)

### Code Refactoring

* migrated to a Bun workspace monorepo (build, lint, and test now run from the repo root via tsdown, ESLint flat config, and vitest)
