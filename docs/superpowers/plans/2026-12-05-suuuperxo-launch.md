# SuuuperXO Launch Implementation Plan

> **For agentic workers:** Use superpowers:subagent-driven-development for task-by-task execution after plan review. The orchestrator owns dispatch, integration and verification. Steps use checkboxes for tracking.

**Goal:** Ship an iOS and Android game that friends can start from a private invite, finish on separate phones, and rematch together.

**Architecture:** Flutter renders local and online games through the same board. Firebase Auth provides guest sessions, Cloud Functions own online commands, and Firestore publishes confirmed room state. Dart owns offline play and bots. Shared fixture cases keep the online and offline rules in sync.

**Tech stack:** Flutter, Dart, Riverpod, GoRouter, Firebase Auth, Firestore, TypeScript Cloud Functions, platform billing, Google Mobile Ads.

**Spec:** [SuuuperXO launch design](../specs/2026-12-05-suuuperxo-launch-design.md).

## Global constraints

- Protect existing uncommitted changes. Git stays read-only unless the owner explicitly authorizes a Git write. Resolve file ownership and workspace choice before implementation.
- Offline tutorial, same-device play and three bot levels run without Firebase. Online rooms hold two guests and offer untimed or 15-, 30- and 60-second turns. Server time decides online outcomes.
- Gameplay and room options stay free. Remove Ads and cosmetic themes use restorable non-consumable store products. Ads stay out of the tutorial, first result, lobby, match, and rematch flow.
- Start with the Firebase Emulator Suite. Confirm Blaze billing before enabling cloud deployment. Production signing, rollout and live ad activation require their own release decisions.
- Keep the `Play Together` flow primary, use real stats, and remove placeholder features from launch entry points.
- Use one concrete Flutter widget per Dart file, generated ARB messages for player-facing copy, and `AppTypography` and `AppSpacing` tokens. Run `flutter gen-l10n` and `dart run tool/check_ui.dart` before handing over UI changes.

## Review focus

- Lost responses and racing submissions preserve turn ownership and count a move once. **Tasks 2–3**.
- A delayed timeout for an old deadline cannot end an active match or a rematch. **Task 3**.
- Reconnect can deliver cached and older state. The board remains readable and only accepts moves once it has current state. **Task 5**.
- A pending bot move cannot land after undo, exit, restart, or switching sessions. **Task 6**.
- A pending or restored purchase keeps ads suppressed until verification resolves. A rematch stays available even when an ad fails. **Tasks 11–12**.

## Plans and dispatch order

| Packet | Owner and model | Starts after | Acceptance |
|---|---|---|---|
| 1. Rules and wire contract | Orchestrator fixes the contract, `gpt-6-luna` implements the fixtures | Plan review | The Dart and TypeScript suites read the same cases and agree. |
| 2–3. Room authority and deadlines | `gpt-6-luna` for bounded code and tests, orchestrator owns transaction and timeout semantics | 1, then 2 before 3 | Emulator verifies auth, invite lifecycle, move ordering, expiry, and rematch. |
| 4–5. Flutter board and room client | `gpt-6-luna` per packet, orchestrator owns root routing and initialization | 1 for 4, 2–4 for live integration in 5 | Same-board local and online behavior, then a two-device match with reconnect and rematch. |
| 6–8. Offline play and accessibility | `gpt-6-luna` per packet, orchestrator reviews gameplay and device behavior | 1 and 4, then local state before save/resume | Bots, tutorial, real history and adaptable board verified end to end. |
| 9–12. Invite, privacy and commerce | `gpt-6-luna` per packet, orchestrator owns final platform wiring and approvals | Start pure parser, landing page and fake commerce against the contracts. Connect to live paths after 5 and 7. | Real invite handoff, account deletion, sandbox restore, test ads and consent paths. |
| 13. Beta and stores | Orchestrator with bounded `gpt-6-luna` review help | Product work passes and release inputs are available | Signed builds, cross-device beta evidence, passing release checklist. |

- [Private rooms and shared game board · Tasks 1–5](2026-12-05-suuuperxo-private-rooms.md)
- [Offline game and board polish · Tasks 6–8](2026-12-05-suuuperxo-offline-polish.md)
- [Invites, commerce and release · Tasks 9–13](2026-12-05-suuuperxo-release.md)

**Critical path.** Lock Task 1 first. Backend contracts and board extraction give the client team stable boundaries. Task 5 is the first integration checkpoint. After it, continue offline polish and the release integrations in dependency order. Keep Cloud Functions deployment, production ads and store submission off the critical path to local verification.

## How the orchestrator runs the work

- [x] Ask three lower-tier planning agents to inspect backend, Flutter and release seams without editing. Integrate their findings here.
- [ ] Give each implementer only its numbered task, relevant policy, required interfaces, file ownership, exact verification and report path. Use `gpt-6-luna` for bounded work. Keep the match contract, concurrent state review and final integration with the orchestrator. Escalate only when the task exposes a specific gap that warrants it.
- [ ] Use one implementation writer at a time in a shared checkout. Overlap independent research, review, or verification against stable inputs. With authorized isolated checkouts based on the same current baseline, parallelize work with disjoint files. The orchestrator integrates root routing, initialization and dependency edits.
- [ ] For each task, track `ready → in progress → reviewed → verified` in the execution ledger. Request a short report with touched files, failing/passing commands and unresolved concerns. Give reviewers the relevant diff and acceptance cases. Resolve small findings directly and keep cross-cutting checks with the orchestrator.
- [ ] At each milestone, run `flutter analyze --no-pub`, `flutter test --no-pub`, the named backend commands where applicable, and `git diff --check`. Record actual results. Keep the device matrix and beta feedback as separate release evidence. The pre-plan baseline already has 13 informational analyzer findings to account for.

**Release inputs:** Firebase deployment project and billing, domain and platform association records, App Store Connect and Play app/product setup, test and production ad configuration, signing identities, and target countries and age groups. Start local work with demo Firebase and fake store adapters. The release plan identifies the first step that needs each input.
