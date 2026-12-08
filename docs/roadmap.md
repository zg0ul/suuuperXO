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

## Phase 0: staging readiness

- ✅ dev/staging/prod flavors on Android and iOS, separate app IDs and names ([environments.md](environments.md))
- ✅ Flavor-aware Firebase selection. Prod fails loudly.
- ✅ Android upload key and signing via `key.properties`
- ✅ Staging release AAB and iOS staging release build compile
- ⛔ **Owner:** Play Console app plus internal test track, upload first AAB
- ⛔ **Owner:** App Store Connect app record plus distribution cert, first TestFlight upload
- ⬜ Two physical devices on different networks: background/reopen, network drop, opponent disconnect, rematch
- ⬜ Own `suuuperxo-staging` Firebase project (Blaze). Staging shares dev until then.
- ⬜ Subtle staging icon badge

## Phase 1: core experience and polish

- ⬜ Remove placeholder Home content (Wild/Tournament chips, fake rating) or wire it to real data
- ⬜ **Bottom nav redesign.** Today's tabs are Home, Play (modes), Stats and Shop. Puzzles, Ranked and Profile don't exist yet, so they would be placeholder tabs. Proposal: keep 4 tabs with a raised central Play built from the "mini 3×3 grid" mark (concept C), add a selection animation and a light haptic, and hide the nav in matches. Add tabs as features ship.
- ⬜ Board accessibility. Cells are not in the semantics tree; device automation and VoiceOver can't see them.
- ⬜ Commit and finish bot difficulties (tests exist in `test/features/game/domain/bot_engine_test.dart`)
- ⬜ Game feel: placement spring, capture celebration, free-move explanation, haptics, reduced motion
- ⬜ Onboarding/tutorial on the real board

## Phase 2: monetization and social launch

- ⬜ AdMob with test ads enforced in non-prod, banners on non-gameplay screens, interstitial policy
- ⬜ Remove-ads purchase (RevenueCat proposed in the release plan)
- ⬜ Analytics and Crashlytics per environment (needs per-flavor Firebase app registrations)
- ⬜ HTTPS invite links (needs a domain)
- ⬜ Production Firebase project

## Phase 3+

Ranked Elo and matchmaking, daily puzzles (verified with exact search), XP and achievements, async matches, Blitz, Chaos (Free Move and Redirect only at first), cosmetics, seasons and tournaments. See the product brief. These stay ⬜ until playtest data justifies them.

## Open decisions: the new brief vs. the 2026-12-05 launch spec

| Topic | Launch spec | New brief | Needs decision |
|---|---|---|---|
| Interstitial spacing | every 3 matches, ≥10 min | every 3–5 matches, ≥180 s | which cap |
| Ranked, puzzles | out of first release | Phase 3 roadmap | confirm first release stays friends-only |
| Turn timer | Speed: 15/30/60 s per turn | Blitz: 2 min bank + 2 s increment | keep both or replace |
| Banners | none (interstitials only) | banners on Home/results/leaderboards | add banners? |
