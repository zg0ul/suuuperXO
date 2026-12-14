# suuuperXO roadmap

The living, prioritized backlog. The detailed design and task plans live in [`docs/superpowers/`](superpowers/specs/2026-12-05-suuuperxo-launch-design.md). This file tracks status and order. Update it when a milestone lands.

Status key: ✅ done · 🟡 partial · ⬜ proposed · 🧪 experimental · ⛔ blocked

## Current state (audited 2026-12-08)

- **Stack:** Flutter 3.50.2 (FVM), Riverpod 3, GoRouter, Firebase Auth/Firestore/Functions v2 (europe-west1, Node 22). CI runs analyze, tests, UI-convention checks, Functions lint/tests and emulator suites.
- **Game engine:** ✅ Dart `GameRepository` plus TypeScript `game_rules.ts`, kept in parity through shared fixtures in `test/fixtures/`.
- **Local play:** ✅ same device. 🟡 bot (Easy/Medium/Hard `bot_engine.dart`, uncommitted WIP on `main`).
- **Online private rooms:** ✅ Playful design, create, share an invite link, join by link or code, server-authoritative moves, resign, rematch votes and Speed deadlines, deployed to `suuuperxo-dev`. Cross-platform play was verified on 2026-12-08 (iOS sim dev build ↔ Android emulator staging release build).
- **UI:** ✅ dark neon identity, design tokens (`AppSpacing`/`AppTypography`), ARB l10n in English and Arabic (right to left, board unmirrored; Arabic awaits a native-speaker review). 🟡 Home still shows placeholder modes (Wild, Tournament) and a fake rating (1,240). Shop and stats are partly placeholder.
- **Daily puzzles:** 🟡 generated on the phone each day, solve tracking and streak (uncommitted, `feat/puzzles`).
- **Not started:** purchases, ranked.

## Branches

`dev` → dev flavor, integration branch (feature branches merge here once tested). `staging` → what testers get (promote from `dev`). `main` → production (promote from `staging` only).

## Phase 0: staging readiness

- ✅ dev/staging/prod flavors on Android and iOS, separate app IDs and names ([environments.md](environments.md))
- ✅ Flavor-aware Firebase selection. Prod fails loudly.
- ✅ Android upload key and signing via `key.properties`
- ✅ Staging release AAB and iOS staging release build compile
- ✅ Play internal testing live with 1.0.0 (2) for the "friends & family" list (2026-12-11)
- 🟡 App Store Connect record exists; TestFlight needs a distribution certificate, the first build and test information
- 🟡 Multiplayer resilience (2026-12-08, iOS sim ↔ Android emulator on `suuuperxo-dev`): ✅ resume room after app kill, ✅ rematch (marks swap), ✅ offline input gating + auto-reconnect, ✅ background/foreground. ⬜ Two physical phones on different networks, opponent abandoning mid-match
- ⬜ Own `suuuperxo-staging` Firebase project (Blaze). Staging shares dev until then.
- ⬜ Subtle staging icon badge

## Phase 1: core experience and polish

- ✅ Removed fake Home/Mode content (Wild, Tournament, fake rating)
- ✅ Placeholders removed: Settings (colour-blind, Google sign-in, Rate/Privacy/Contact, theme picker, unwired sound/music/hints toggles), Shop coin economy (themes free during testing, Remove Ads "Coming soon"), Stats sample data
- ✅ Settings persisted (SharedPreferences); onboarding only on first launch
- ✅ Stats from real local history: games vs the bot and online rooms (same-device games not counted). ✅ Online results that finish while the app is closed (synced from `players/{uid}/results` when Stats opens, server completion time, dedup survives the 100-entry cap). 🟡 Results now store their mode and move count (2026-12-14), so a match whose room has moved on no longer shows as Classic with 0 moves; needs a Functions deploy
- 🟡 Sound effects (moves, captures, Speed countdown, result jingles; Settings toggle). ⬜ Music, move hints
- ✅ Bottom nav: Home · Stats · raised Play (3×3 brand mark) · Shop · Settings, persistent `StatefulShellRoute`, animated selection, haptic, hidden in matches. Add Puzzles/Ranked tabs when they ship. Play label aligned with side labels
- ✅ Board accessibility: per-cell and per-board screen-reader labels; semantic tap plays the move
- ✅ Bot opponents (Easy → Impossible, MCTS on a background isolate)
- ✅ Game feel v1: placement spring, capture animation, state-driven haptics (local, bot, online), reduced motion
- ✅ First launch asks "Know how to play?": learn the rules or go straight Home. ✅ How to play from Home and Settings: the rules with diagrams, and a coached practice game against the easy bot where a tip and an arrow explain every move and Hint suggests one. 🟡 Daily puzzles: a new win-in-2 or win-in-3 every day, generated and checked on the phone, with hints and a streak
- ✅ Game feel v2: winning-line animation on small and macro boards (local, bot, online), result held until the line is seen. ✅ Free-move explanation (names the finished board). 🟡 Sound

## Engineering foundation

- ✅ Agent rules (`AGENTS.md`, `functions/AGENTS.md`), [architecture](architecture.md) and [illustrated guide](how-it-works.html) (2026-12-11)
- ✅ Import boundaries, formatting and stricter lints enforced by `tool/check.sh`, locally and in CI
- ⬜ Clear the 15 known boundary exceptions (see "Known structural debt" in architecture.md)

## Phase 2: monetization and social launch

- 🟨 AdMob: interstitials at breaks and one bottom banner (build 5), test units outside prod release builds, real ids in prod, consent messages and the iOS ATT explainer published, Settings → Ad privacy choices. Waiting on AdMob account and app approval, see docs/environments.md.
- ⬜ Remove-ads purchase (RevenueCat proposed in the release plan)
- 🟡 Analytics and Crashlytics per environment: dev/staging Firebase apps registered, Crashlytics + `AppAnalytics` API in (docs/environments.md). Match, practice, room, invite and ad events wired (2026-12-14). ⬜ Owner: link Google Analytics in the Firebase console (`suuuperxo-dev` and `suuuperxo`); the config files carry no measurement ID, so events may not be processed until then.
- 🟡 HTTPS invite links: app, website and tests are in (2026-12-11). ⬜ Verified on phones with the deployed website
- ✅ Production Firebase project `suuuperxo` (2026-12-11)
- ✅ **Privacy promises kept (2026-12-11).** Closed rooms, invites and receipts are purged a day after closing. Settings → Delete online data deletes the player's identity, results and counters at once and removes their ID from opponents' results. ⬜ Deploy to production and verify there.

## Phase 3+

Ranked Elo and matchmaking, XP and achievements, async matches, Blitz, Chaos (Free Move and Redirect only at first), cosmetics, seasons and tournaments, richer Stats (win streak, average game length, recent-form chart, computed from match history). See the product brief. These stay ⬜ until playtest data justifies them.

## Decisions: the new brief vs. the 2026-12-05 launch spec (decided 2026-12-08)

| Topic | Decision |
|---|---|
| Interstitial spacing | Launch-spec cap: at most one per 3 finished matches and ≥10 min apart; never mid-match |
| Ranked, puzzles | First release is friends-only (local, bot, private rooms). Ranked stays Phase 3; daily puzzles were brought forward on 2026-12-14 (no server needed) |
| Turn timer | Keep Speed (15 s per turn). Blitz (bank + increment) is a separate Phase 3 mode |
| Banners | None at launch |
| Backend (2026-12-11) | Stay on Firebase; no custom VPS backend |
