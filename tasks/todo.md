# Phase 0 — Staging readiness (branch `feat/flavors`)

Decisions (2026-12-08): prod ID `com.zg0ul.suuuperxo` (never uploaded), dev/staging use `.dev`/`.staging` suffixes.
Staging uses the `suuuperxo-dev` Firebase project for now. Firebase writes not authorized this session.

- [x] Baseline: analyze clean, 106 tests pass (includes uncommitted bot WIP)
- [x] Android productFlavors dev/staging/prod, display names, drop google-services plugin (Dart supplies options)
- [x] Android upload keystore outside repo + `key.properties` signing
- [x] iOS build configurations + schemes per flavor, Podfile mapping, display names
- [x] Dart: flavor → Firebase options; prod fails loudly
- [x] Docs: `docs/environments.md`, `docs/roadmap.md`, README update
- [x] Verify: analyze, tests, check_ui, `flutter build apk/appbundle` per flavor, iOS simulator build per flavor, dev room creation against suuuperxo-dev
- [x] Knowledge-base note: https://github.com/zg0ul/zg0ul-notes/pull/55

## Verification results (2026-12-08)
- analyze: no issues · tests: 108 pass (incl. 2 new flavor tests) · check_ui: pass
- Android: dev debug APK; staging + prod release AABs signed with upload key (SHA-256 70:D3…B8:99); package/labels checked with aapt2
- iOS: dev/staging/prod simulator builds; staging release (no codesign) → com.zg0ul.suuuperxo.staging / "suuuperXO Staging"
- Live: iOS sim (dev) created room on suuuperxo-dev, Android emulator (staging release) joined, moves synced both ways, resign result shown on both
- Not verified: physical devices on separate networks, backgrounding/reconnect, rematch, uploads to TestFlight/Play (owner actions)
