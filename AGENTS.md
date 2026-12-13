# Agent Guidelines

## Browser Support

This project targets **Baseline Widely Available** for web implementations.

Capacitor 9 supports iOS 16+, Android 8+ (API 26, Chrome WebView 60+), and
modern Chrome, Firefox, Safari, and Edge. Because some of these APIs are newer
than the minimum supported iOS version, web plugins must degrade gracefully
when those APIs are absent:

- `navigator.permissions` (Safari 16+)
- `navigator.storage.estimate()` (Safari 17+)
- `addEventListener(..., { signal })` (Safari 15.4+)

Do not add polyfills or runtime dependencies for these APIs. Prefer feature
detection and documented fallbacks.

## Hardware APIs

The following APIs are not Baseline and must remain progressive enhancements:

- Battery Status API (`battery`): Chromium-based only.
- Network Information API (`connection`): Chromium-based details only.
- Generic Sensor API (`sensors`): Chromium-based only.

These plugins must throw a clear unavailable error or return documented
fallback values when the underlying API is missing. Firefox and Safari must not
crash or leak unsupported values.

Document browser limitations in the package README. The VitePress copies under
`docs/plugins/` are generated from those READMEs.

## Verification

Run from the repository root:

```sh
bun run test
bun run typecheck
bun run lint
bun run --cwd docs sync
```

Run `bun run build` when changing package output or exports.
