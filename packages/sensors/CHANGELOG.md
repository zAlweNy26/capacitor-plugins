# Changelog

All notable changes to this project will be documented in this file. See [commit-and-tag-version](https://github.com/absolute-version/commit-and-tag-version) for commit guidelines.

## [1.2.0](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-sensors@1.1.0...capacitor-sensors@1.2.0) (2026-12-13)


### ⚠ BREAKING CHANGES

* **sensors:** requires Capacitor 9, iOS 16+ and Android 8+ (API 26).

### Features

* **sensors:** upgrade to Capacitor 9 and raise platform baselines ([d7fecfc](https://github.com/zAlweNy26/capacitor-plugins/commit/d7fecfc196c5aee26e4f103cc546c5312c9d63a2))

## [1.1.0](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-sensors@1.0.3...capacitor-sensors@1.1.0) (2026-12-13)


### Features

* **sensors:** add cross-browser sensor fallbacks and permissions ([e235af3](https://github.com/zAlweNy26/capacitor-plugins/commit/e235af3fa5f4c5d3bc696f586ed2e0fce8b299c2))
* **sensors:** add iOS support ([cda2cdd](https://github.com/zAlweNy26/capacitor-plugins/commit/cda2cddd2493b8b7f744ac51fd03b14f00eb2282))

## [1.0.3](https://github.com/zAlweNy26/capacitor-plugins/compare/capacitor-sensors@1.0.2...capacitor-sensors@1.0.3) (2026-12-12)


### Features

* add connection plugin ([#1](https://github.com/zAlweNy26/capacitor-plugins/issues/1)) ([3a61204](https://github.com/zAlweNy26/capacitor-plugins/commit/3a61204043b427757342622f4c5a7d6a74fc51de))

## 1.0.2 (2026-07-09)

### ⚠ BREAKING CHANGES

* upgraded to Capacitor v8 (peer dependency bumped to `@capacitor/core >=8.0.0`)

### Code Refactoring

* migrated to a Bun workspace monorepo (build, lint, and test now run from the repo root via tsdown, ESLint flat config, and vitest)
