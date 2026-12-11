# New logo and choosable app icons (2026-12-11)

- [x] Zoom is the default icon (iOS, Android, website favicon); Pop and Board can be chosen in Settings
- [x] One SVG master per icon, rendered by `tool/build_icons.swift`
- [x] Checked on the iPhone 17 Pro simulator (debug) and a Pixel 8 Pro emulator (release)
- [ ] Owner: upload the 512 px icon to the Play Console listing; ship a new build to testers
- [ ] Separate, older bug: on the Pixel emulator Flutter's raster thread sometimes crashes (SIGSEGV in libflutter, Impeller on OpenGLES) after returning from the home screen. Staging 1.0.0 (2) does it too (2 of 8 tries). Check on a physical phone

Verified: default icon, every switch, the choice after a restart, Android reopening by itself, invite links with an alternate icon.
Not verified: physical phones, launchers other than Pixel's, updating over a Play or TestFlight install.

# Two-phone playtest fixes (2026-12-11)

- [x] Back slides back: setup is pushed, a match replaces setup, invite links open above Home
- [x] Back during a local match opens the menu instead of leaving (Android back used to close the app)
- [x] Your own online move shows at once; a refusal takes it back, a lost reply keeps it next to Retry
- [x] Shape is the letter, colour is the player: a mascot and its marks share a colour that a rematch never changes; themes dress both players
- [x] The friend's real mascot comes from the room (server and app)
- [x] `createRoom`, `joinRoom` and `previewRoom` deployed to `suuuperxo-dev` (2026-12-11)
- [ ] Owner: redeploy the website, the privacy page now mentions the chosen character (before or with the functions)
- [ ] Owner: try it on the two phones with a new build; play five rematches and see whether anyone mixes up their side
- [ ] Owner decision: keep one `submitMove` instance warm so the friend's phone updates faster (adds monthly cost)

Verified with tests on the real router and a fake server, the functions emulator tests, and rendered screenshots. Not verified: phones, real network timing.

# Friends can play: rooms redesign, invite links, test tracks (2026-12-11, `feat/room-invites`)

- [x] Rebuild rooms on the Playful design: create, join, lobby, match, result
- [x] Invite links per flavor; app, native projects, website and a test that they agree
- [x] Show an error at once when the connection fails (Riverpod retried silently)
- [x] Fix emulator mode on iOS (broken since the Crashlytics config landed)
- [x] Merge to dev (#5); promote only `website/` to staging (#6) and main (#7)
- [x] Website redeployed; live link files verified, Android reports the domain as verified
- [x] Fix the Android release build crashing at launch (shrinker removed WorkManager's database constructor)
- [x] Staging AAB
- [ ] Staging IPA: blocked, Xcode's Apple account login was rejected
- [ ] Tap a real invite link in another app on both platforms
- [x] Play internal testing: 1.0.0 (2) live
- [ ] Redeploy the website with Play's current signing key (81:AC…), or links open the browser on testers' phones
- [x] TestFlight: 1.0.0 (2) uploaded and validated, "Friends" external group with a public link (50 testers)
- [ ] TestFlight, owner: enter the review contact, then submit build 2 for Beta App Review

Verified on the iOS simulator against local emulators, with a scripted friend: create, share sheet, friend joins, both move, resign, rematch with swapped marks, return Home; paste a whole message, preview, join as guest, 30 s timer, opponent leaves.
Website container checked locally: join pages, link files as JSON, hidden files 404.
Live on `suuuperxo-dev`: iOS simulator (staging debug) hosted, Android emulator (staging release) joined from the link, cold and warm; moves both ways, rejoin, resign.
Not verified: links tapped in another app, physical phones.

# Phase 0 — Staging readiness (branch `feat/flavors`)

## Game website (2026-12-09)

Approved approach: plain HTML/CSS in `website/`, self-hosted on the user's VPS. Match the game's Fredoka/navy/yellow/teal/pink visual identity. Contact: suuuperXO@zg0ul.com. No deployment or Git writes authorized.

- [x] Inspect brand, game rules, and repo conventions; record intended release scope.
- [x] Build landing page, shared local assets/styles, privacy draft, and deletion instructions.
- [x] Add SEO metadata and VPS instructions; treat suuuperxo.zg0ul.com as provisional until owner confirms it.
- [x] Independently review links, accessibility, responsive rendering, and policy claims.
- [x] Record checks and remaining launch decisions (email routing, domain, account methods, deletion/retention practices, store links).

Design: nine-board game becomes the landing page's main interactive rules illustration. Native brand takes precedence over generic design-skill palette/shadow rules. Planned accounts/rankings must be labeled as upcoming. Policy pages stay explicitly draft/noindex until operational practices are settled; do not invent deletion deadlines or retention periods.

Verification: render desktop/mobile, check local navigation/assets, exercise the rules demo with mouse/keyboard and without JavaScript, and verify the VPS example serves only static files. No Flutter changes needed.

Website verification (2026-12-09):
- Chrome checks: all three pages at 1440/768/390/320px; no horizontal overflow, missing local links/assets, or JS exceptions; Fredoka loaded; unique titles/descriptions; draft policies are noindex.
- Rule explorer: all nine position mappings correct, only one selection active, targets at least 24px even at 320px, native Enter activation works. Landing content remains readable with JavaScript disabled. Reviewed desktop, tablet and phone renders.
- `node --check website/assets/site.js` and `git diff --check`: pass. Temporary browser check: `/tmp/suuuperxo-website-qa/check.mjs`; screenshots alongside it.
- Fresh static review: unconfirmed deletion verification/confirmation promise removed. Mobile overflow traced to decorative stars and fixed at their positions; legal-page mobile back link restored.
- Design inspector: 0 failures with explicit existing-brand/layout allowances (sticker shadows, labels, symbols, board illustration instead of stock pictures, limited motion). Two accepted warnings: decorative game glyphs inflate the font-size count; no honest gameplay footage is available. Source style lint flags these intentional brand patterns; it is not claimed clean.
- VPS Caddy example reviewed against upstream docs; Caddy is not installed here, and no VPS deployment or live DNS/mailbox test was performed. Final domain, working email routing, data practices/retention/deletion and store links remain launch decisions in `website/README.md`. Legal pages are drafts, not ready for Play submission.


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

## Website UX review (2026-12-09)

- [x] Fresh critic reviews rendered desktop/mobile, interactions and legal-page navigation without the original design rationale.
- [x] Apply material findings and remove confusing or unnecessary patterns while preserving game branding.
- [x] Recheck responsive layouts, rules interaction, keyboard access, local links and draft policy status; refresh shared preview.

UX review verification:
- Fresh critic found five material issues: unclaimed winning mini-boards, missing free-move exception, undersized demo buttons, premature readiness copy/noninteractive platform pills, and broken-looking no-JS demo. Also fixed misleading legal Home labels, added skip links, enlarged footer targets and button feedback.
- Confirmed rule exception against `game_repository.dart:218-234`; no unfinished hero board now contains a winning line (browser check across all eight winning patterns).
- T3 browser measurements at 320/390/600/768/801/850/1001/1440px: no positive horizontal overflow, demo cells >=45.9px, footer links >=44px. A 2px overflow at 1001px was traced to the right decorative star and fixed by anchoring it inside the illustration.
- All nine selections mapped to the correct destination with one active cell. Real click → Tab → Enter selected top-center and updated live status. Script-blocked sandbox frame: no grid controls or contradictory prompt visible, static explanation visible.
- Local link HEAD checks: no failures. Both legal pages at 320px: no overflow, Home navigation, skip link/main target, draft noindex preserved. `node --check website/assets/site.js` and `git diff --check` pass.
- Refreshed social card from corrected hero in browser; refreshed the user's existing preview, closed review/test tabs. No deployment or policy status change.

## Coolify deployment preparation (2026-12-09)

- [x] Confirm domain `suuuperxo.zg0ul.com`; use user's existing Coolify GitHub deployment workflow.
- [x] Add `website/Dockerfile` using official Nginx stable-alpine, port 80, explicit public-file copies; deny-by-default `website/.dockerignore`.
- [x] Document Coolify Dockerfile build pack, base `/website`, Dockerfile `/Dockerfile`, exposed port `80`, HTTPS domain, optional health check, local commands and post-deploy routes. Remove provisional domain wording and superseded Caddy instructions.
- [x] Check all COPY source paths, image destinations, confirmed domain metadata, and `git diff --check`.
- [ ] Build/run container: Docker CLI exists, but `docker info` reports it cannot connect to the Docker daemon. Runtime verification remains for Coolify or a running local Docker engine.
- [ ] Owner commits/pushes website files and deploys through Coolify; no Git writes or production deployment performed by agent.

## Website promotion PRs (2026-12-09)

- [x] Inspect remote branches: staging was absent; remote dev contained 76 commits beyond remote main. Isolated website tree from 58b7f86 on release/website (c6aa791) without changing the working checkout.
- [x] Create staging from remote main; open and merge website-only staging PR https://github.com/zg0ul/suuuperXO/pull/1 after GitGuardian passed. Merge head ac1ec9187ba2e17dacc39587e256afa4f45f971d.
- [x] Open production PR https://github.com/zg0ul/suuuperXO/pull/2 (staging → main), leave unmerged for owner. Verified mergeable, GitGuardian passed, no pending/failed checks or unresolved threads. Remote compare confirms exactly 16 added website files and no game changes.
- [x] Preserve uncommitted task notes and unrelated work/. No worktrees created. Used authenticated HTTPS/CLI for writes because origin SSH authentication failed and connected GitHub integration lacked write permissions.

## Finalize website policies (2026-12-09)

- [x] Read existing policy drafts and release spec; confirm website production PR #2 is merged.
- [x] Confirm working deletion mailbox, intended age audience, and retention/request handling commitments with owner: mailbox operational, 13+, seven-day cleanup, verified deletion within 30 days (2026-12-10).
- [x] Prepare comprehensive privacy and deletion text tied to release scope and SDK disclosures; fresh content review found no material findings.
- [x] Update and verify website policy pages, navigation, metadata and sitemap.
- [x] Commit website-only changes and merge verified staging/production PRs after required owner facts are resolved.

Policy finalization results (2026-12-10):
- Final effective date December 10, 2026; removed draft notices/noindex, added provider disclosures, confirmed retention/deletion and 13+ audience, mailto deletion subject, updated footer labels/sitemap. README records unverified backend cleanup/deletion/guest identification/in-app path and production SDK setup before game release.
- Chrome checks: homepage/privacy/deletion at 320/390/1440px; content, indexability/canonical metadata, local links/assets, main headings, contact/date/deadline, deletion subject, footer targets and no overflow/JS exceptions passed. Reviewed mobile privacy and desktop deletion renders. Test script/screenshots: /tmp/suuuperxo-policy-qa/. Source formatted; node syntax and git diff checks passed.
- Commit on dev: d4623e0. Isolated website-only release commit ab86b5f; exactly five website files changed. Temporary-index safety check preserved working tree/index; no worktrees created.
- Merged staging PR https://github.com/zg0ul/suuuperXO/pull/3 and production PR https://github.com/zg0ul/suuuperXO/pull/4 after GitGuardian passed, mergeable state/no unresolved threads; production main head 3e80b24. Remote main website tree cbde9d8290f5ee75fbdc6afcc5b98941fd606b9d exactly matches reviewed local website.
- Public HTTP verification was blocked by Cloudflare HTTP403/error1010. Live redeployment/content not confirmed from this environment; no Cloudflare or Coolify settings changed. No claim of completed app-side deletion or cleanup verification.

## Engineering rules and guide (2026-12-11)

- [x] `AGENTS.md` as the single agent rules file, `CLAUDE.md` importing it, separate rules for `functions/`.
- [x] `tool/check_architecture.dart` with tests; 17 existing violations listed as shrink-only exceptions.
- [x] `tool/check.sh` used locally and by CI; formatting and stricter lints enforced (import order and whitespace cleaned up once).
- [x] `docs/architecture.md`, `docs/how-it-works.html`, README and roadmap updates.
- [ ] Owner reviews and commits. The CI workflow change has not run on GitHub yet.
- [ ] Next, needs owner go-ahead: seven-day cleanup and account deletion (release blocker), then clear the boundary exceptions.
