# Changelog

All notable changes to this project will be documented in this file. See [commit-and-tag-version](https://github.com/absolute-version/commit-and-tag-version) for commit guidelines.

## [1.2.0](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-battery@1.1.0...capacitor-battery@1.2.0) (2026-12-13)


### ⚠ BREAKING CHANGES

* **battery:** requires Capacitor 9, iOS 16+ and Android 8+ (API 26).

### Features

* **battery:** upgrade to Capacitor 9 and raise platform baselines ([ba1fac6](https://github.com/zAlweNy26/capacitor-plugins/commit/ba1fac6d3c3a0086cffa54ba23f868880318f2b7))

## [1.1.0](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-battery@1.0.1...capacitor-battery@1.1.0) (2026-12-13)


### Features

* **battery:** add iOS support ([f2799ba](https://github.com/zAlweNy26/capacitor-plugins/commit/f2799baabd1609fa17f31bac09f1bab96ca1a8a7))
* **battery:** add web battery data and resilient event handling ([d86d2c9](https://github.com/zAlweNy26/capacitor-plugins/commit/d86d2c966fc108588585a5d2b2be71a9bb5e78d8))

## [1.0.1](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-battery@1.0.0...capacitor-battery@1.0.1) (2026-12-12)


### Features

* add connection plugin ([#1](https://github.com/zAlweNy26/capacitor-plugins/issues/1)) ([3a61204](https://github.com/zAlweNy26/capacitor-plugins/commit/3a61204043b427757342622f4c5a7d6a74fc51de))

## 1.0.0 (2026-07-09)

### ⚠ BREAKING CHANGES

* upgraded to Capacitor v8 (peer dependency bumped to `@capacitor/core >=8.0.0`)

### Code Refactoring

* migrated to a Bun workspace monorepo (build, lint, and test now run from the repo root via tsdown, ESLint flat config, and vitest)
