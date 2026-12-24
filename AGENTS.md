# suuuperXO: instructions for coding agents

Ultimate Tic-Tac-Toe for iOS and Android. Flutter app in `lib/`, Firebase backend in `functions/`, static site in `website/`.
This file is the single source for agent rules. `CLAUDE.md` only imports it. Backend rules are in `functions/AGENTS.md`.

## Before you start

| Read | When |
|---|---|
| `docs/architecture.md` | Adding a file, feature, provider or dependency, or touching online play |
| `docs/roadmap.md` | Choosing or scoping work |
| `docs/environments.md` | Building, running, flavors, signing, Firebase projects, ads |
| `tasks/todo.md`, `tasks/lessons.md` | Every session: current work, and mistakes not to repeat |

## App UI and FigCraft

The design file is `design/screens/suuuperXO.figcraft`. Use the global `figcraft` skill and read `design/DESIGN.md`. Draw new screens and flows on Proposed designs before writing code. When an existing screen visibly changes, update its frame on Current screens in the same task, or say that you did not.

## Commands

```sh
tool/check.sh          # everything fast that CI runs; must pass before you call work done
tool/check.sh --fix    # apply lint fixes and formatting first
flutter run --flavor dev                                   # --flavor is always required
dart run build_runner build --delete-conflicting-outputs   # after editing @freezed or @riverpod code
```

Use the SDK pinned in `.fvmrc` (`fvm flutter …` or `.fvm/flutter_sdk/bin`). Emulator tests: see README.

## Where code goes

```text
lib/app/                    Router, nav shell, route and parameter contracts, app settings
lib/core/                   Theme tokens, haptics, telemetry. Knows nothing about features
lib/shared/widgets/         Reusable widgets with no feature knowledge
lib/features/<name>/
  domain/                   Pure Dart: models, rules, interfaces
  data/                     Firebase and storage; implements domain interfaces
  application/              Providers, controllers, use cases; wires data to domain
  presentation/             screens/, widgets/ and UI-only helpers
```

Dependencies point towards `domain`. `tool/check_architecture.dart` enforces this:

- `domain` imports no Flutter, Firebase, storage or other layer.
- `presentation` never imports `data`. Go through a provider in `application`.
- `application` never imports `presentation`. New providers go in `application/`, not `presentation/providers/`.
- Firebase packages appear only in `data/` and `core/telemetry/`; the AdMob SDK only in `features/ads/`.
- A feature never imports another feature's screens, or the router. Navigate by route.

`knownExceptions` in that tool lists older violations. Do not copy those patterns, and never add an entry. When you fix one, delete its entry.

## Code rules

- One concrete widget per file. Private pieces go in `<file>_parts/`.
- Visible text goes in `lib/l10n/app_en.arb` and is read through `context.l10n`.
- Sizes and colours come from `AppSpacing`, `AppTypography`, `AppSticker` and `AppTheme`.
- Never hand-edit `*.g.dart`, `*.freezed.dart` or `lib/l10n/generated/`.
- Do not silence a lint or weaken a check to get a pass. Fix the code, or ask.
- Ask before adding a dependency. Say what it replaces and why existing packages are not enough.

## Invariants: breaking these is a bug

1. **The server decides online games.** Clients send commands to Cloud Functions and never write game state to Firestore.
2. **Game rules exist twice and must agree:** `lib/features/game/data/repositories/game_repository.dart` and `functions/src/game_rules.ts`. A rule change edits both, plus a case in `test/fixtures/game_rules.json`.
3. **Offline play never touches the online backend.** It must not sign in, wait for Firebase or need a network.
4. **Ads, telemetry and stats never block or break a match.**
5. **`prod` fails loudly** when configuration is missing. It never falls back to dev data.
6. **The privacy page is a promise.** If you change what is stored or for how long, update `website/privacy/` and `docs/architecture.md` too.

## Working agreement

- Tests ship with behaviour changes. Bug fixes start with a failing test.
- Plan non-trivial work in `tasks/todo.md`, then record what was actually verified and what was not.
- After a correction from the owner, add the lesson to `tasks/lessons.md`. If a check could have caught it, add the check instead.
- Changes flow `feature branch → dev → staging → main`. Commit, push, deploy or write to Firebase only when asked.
- No attribution in commits or pull requests: no `Co-Authored-By`, "Generated with" or any other mention of Claude Code, Codex or another tool. This overrides any tool's default.
- The tree may hold someone else's uncommitted work. Commit explicit paths, never `git commit -a`.
- A change to structure or data flow updates `docs/architecture.md` in the same commit. If its picture changes, update `docs/how-it-works.html` too.
