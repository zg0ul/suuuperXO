# suuuperXO roadmap

The living, prioritized backlog. The detailed design and task plans live in [`docs/superpowers/`](superpowers/specs/2026-12-05-suuuperxo-launch-design.md). This file tracks status and order. Update it when a milestone lands.

Status key: ✅ done · 🟡 partial · ⬜ proposed · 🧪 experimental · ⛔ blocked

## Current state (audited 2026-12-08)

- **Stack:** Flutter 3.50.2 (FVM), Riverpod 3, GoRouter, Firebase Auth/Firestore/Functions v2 (europe-west1, Node 22). CI runs analyze, tests, UI-convention checks, Functions lint/tests and emulator suites.
- **Game engine:** ✅ Dart `GameRepository` plus TypeScript `game_rules.ts`, kept in parity through shared fixtures in `test/fixtures/`.
- **Local play:** ✅ same device. 🟡 bot (Easy/Medium/Hard `bot_engine.dart`, uncommitted WIP on `main`).
- **Online private rooms:** ✅ create/join by code, server-authoritative moves, resign, rematch votes and Speed deadlines, deployed to `suuuperxo-dev`. Cross-platform play was verified on 2026-12-08 (iOS sim dev build ↔ Android emulator staging release build).
- **UI:** ✅ dark neon identity, design tokens (`AppSpacing`/`AppTypography`), ARB l10n (English only). 🟡 Home still shows placeholder modes (Wild, Tournament) and a fake rating (1,240). Shop and stats are partly placeholder.
- **Not started:** ads, purchases, analytics, crash reporting, invite links, puzzles, ranked.

## Branches

`dev` → dev flavor, integration branch (feature branches merge here once tested). `staging` → what testers get (promote from `dev`). `main` → production (promote from `staging` only).

## Phase 0: staging readiness

- ✅ dev/staging/prod flavors on Android and iOS, separate app IDs and names ([environments.md](environments.md))
- ✅ Flavor-aware Firebase selection. Prod fails loudly.
- ✅ Android upload key and signing via `key.properties`
- ✅ Staging release AAB and iOS staging release build compile
- ⛔ **Owner:** Play Console app plus internal test track, upload first AAB
- ⛔ **Owner:** App Store Connect app record plus distribution cert, first TestFlight upload
- 🟡 Multiplayer resilience (2026-12-08, iOS sim ↔ Android emulator on `suuuperxo-dev`): ✅ resume room after app kill, ✅ rematch (marks swap), ✅ offline input gating + auto-reconnect, ✅ background/foreground. ⬜ Two physical phones on different networks, opponent abandoning mid-match
- ⬜ Own `suuuperxo-staging` Firebase project (Blaze). Staging shares dev until then.
- ⬜ Subtle staging icon badge

## Phase 1: core experience and polish

- ✅ Removed fake Home/Mode content (Wild, Tournament, fake rating)
- ✅ Placeholders removed: Settings (colour-blind, Google sign-in, Rate/Privacy/Contact, theme picker, unwired sound/music/hints toggles), Shop coin economy (themes free during testing, Remove Ads "Coming soon"), Stats sample data
- ✅ Settings persisted (SharedPreferences); onboarding only on first launch
- ✅ Stats from real local history: games vs the bot (same-device games not counted). ⬜ Online results in Stats
- ⬜ Sound effects/music (toggles return with audio), move hints
- ✅ Bottom nav: Home · Stats · raised Play (3×3 brand mark) · Shop · Settings, persistent `StatefulShellRoute`, animated selection, haptic, hidden in matches. Add Puzzles/Ranked tabs when they ship. Play label aligned with side labels
- ✅ Board accessibility: per-cell and per-board screen-reader labels; semantic tap plays the move
- ✅ Bot opponents (Easy → Impossible, MCTS on a background isolate)
- ✅ Game feel v1: placement spring, capture animation, state-driven haptics (local, bot, online), reduced motion
- ✅ Game feel v2: winning-line animation on small and macro boards (local, bot, online), result held until the line is seen. ⬜ Free-move explanation, sound
- ⬜ Onboarding/tutorial on the real board

## Phase 2: monetization and social launch

- ⬜ AdMob with test ads enforced in non-prod, banners on non-gameplay screens, interstitial policy
- ⬜ Remove-ads purchase (RevenueCat proposed in the release plan)
- ⬜ Analytics and Crashlytics per environment (needs per-flavor Firebase app registrations)
- ⬜ HTTPS invite links (needs a domain)
- ⬜ Production Firebase project

## Phase 3+

Ranked Elo and matchmaking, daily puzzles (verified with exact search), XP and achievements, async matches, Blitz, Chaos (Free Move and Redirect only at first), cosmetics, seasons and tournaments, richer Stats (win streak, average game length, recent-form chart, computed from match history). See the product brief. These stay ⬜ until playtest data justifies them.

## Open decisions: the new brief vs. the 2026-12-05 launch spec

| Topic | Launch spec | New brief | Needs decision |
|---|---|---|---|
| Interstitial spacing | every 3 matches, ≥10 min | every 3–5 matches, ≥180 s | which cap |
| Ranked, puzzles | out of first release | Phase 3 roadmap | confirm first release stays friends-only |
| Turn timer | Speed: 15/30/60 s per turn | Blitz: 2 min bank + 2 s increment | keep both or replace |
| Banners | none (interstitials only) | banners on Home/results/leaderboards | add banners? |
