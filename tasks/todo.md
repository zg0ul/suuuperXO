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

# Phase 2.5 — Playful design system → staging (2026-12-08)

Canonical direction: Premium Playful (canvas https://claude.ai/artifact/C9DjcQhsjG4kDa8RoaH4PH, "C · Playful" rows).
Cosmetics foundation already on dev (0d134ac).

Wave 1 (parallel)
- [x] W1 Design system + shell: Fredoka bundled, Playful tokens, sticker button/card/chip/tag/progress/speech bubble, game nav (Home · Stats · raised PLAY · Locker slot · Settings), restyle Home, Mode, Stats, Settings
- [x] W2 Cosmetics depth: themes own board surface + legal-move/active indicators, silhouette-based characters (+ Bloo, locked), real unlock progress from match history (MatchesCompleted), Pixel symbol (locked), contrast test across every theme × symbol

Wave 2 (parallel, after wave 1 merges)
- [x] W3 Locker replaces Shop: tabs, owned/locked grid, unlock progress rows, item preview (mini board + full board), locked items previewable, ad-free card states
- [x] W4 Match + results: clean competitive board in Playful chrome, solid won boards, mascot results with stat-based messages
- [x] W5 Interactive onboarding: Ola guides 3 real moves on a live board

Ship
- [x] Cross-family critic (2 rounds, Codex gpt-6.1-sol; all findings fixed), simulator walk-through 2026-12-09 (tutorial → Home → bot match → results → Locker) — 249 tests, analyze + check_ui clean
- [ ] Re-skin Player Setup (last legacy screen on the match path)
- [ ] Staging build to tester (needs: tester platform + distribution OK)

Decisions: nav shows only working destinations (Daily/Ranked join when they exist); no banner ads (interstitial at breaks only; unavailable = continue instantly; ad-free = never); unlocks only from conditions the app can actually measure today.
