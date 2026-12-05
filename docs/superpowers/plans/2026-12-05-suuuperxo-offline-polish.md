# SuuuperXO Offline Play and Board Polish Implementation Plan

> **For agentic workers:** Use superpowers:subagent-driven-development for execution. The [launch plan](2026-12-05-suuuperxo-launch.md) defines global constraints, dispatch, review focus and verification. Read your numbered task and the interfaces it consumes.

**Goal:** Make same-device play and solo play complete while improving board readability for all match types.

**Architecture:** Use Dart for offline rule transitions and bots. Save one resumable local match and a result history on the device. Keep shared board input and settings explicit so online, offline and tutorial views can use the same presentation.

**Tech stack:** Flutter, Dart, Riverpod, SharedPreferences, Flutter widget and device verification tools.

**Spec:** [SuuuperXO launch design](../specs/2026-12-05-suuuperxo-launch-design.md).

## Shared interfaces

- Consume the [shared board callback](2026-12-05-suuuperxo-private-rooms.md#task-4-share-the-board-across-local-and-online-sessions) and existing `GameRepository`. Use typed `BotDifficulty { easy, medium, hard }`, while keeping `GameParams` compatible with existing same-device call paths.
- `LocalMatchRecord` holds `schemaVersion`, `matchId`, setup options, committed `GameState`, ordered move history, optional deadline and terminal reason. `MatchSummary` holds `matchId`, source, opponent label, result/reason, completed time and move count. Completed local writes are keyed by `matchId`. Cloud results use the owner-only summary projection from Task 3.
- The orchestrator integrates home, router and `pubspec.*`. Task 6 owns local game lifecycle, Task 7 owns persistence and settings, Task 8 owns board behavior and tutorial. Sequence overlapping files through those owners.

### Task 6: Local play and three bot levels

**Files:** Create `lib/features/game/domain/services/bot_player.dart`, `test/features/game/domain/bot_player_test.dart` and `test/features/game/presentation/local_game_controller_test.dart`. Modify `lib/app/game_params.dart`, `lib/features/setup/presentation/screens/setup_screen.dart`, `lib/features/game/presentation/providers/game_controller.dart` and `lib/features/game/presentation/screens/game_screen.dart`. Generate Riverpod files only if the public provider constructor or signature changes.

- [ ] Write seeded tests for `chooseMove(GameState, BotDifficulty) → ({int boardIndex, int cellIndex})?`. Assert no move in a terminal position and a legal move in every playable fixture. Medium should execute the unique immediate win in a supplied tactical fixture. Hard should avoid a two-ply losing send when a safe move exists. Assert the same seeds produce reproducible test choices and collect meaningful strength comparisons over paired games. Controller tests assert the human cannot play both sides, solo undo returns control to the human, and a late bot result does not apply after undo, reset, disposal or changing match ID. Confirm these fail before implementation.
- [ ] Wire Easy legal sampling, Medium immediate threats and board-send scoring, and bounded Hard lookahead. Run Hard off the UI isolate if profiling shows jank. Apply every returned move through the rules, guarded by match ID and turn. Make same-device undo remove one move and solo undo return to the prior human decision. Use the same terminal timeout outcome for local Speed, pausing its countdown while the app is backgrounded and restoring the remaining time on resume. Remove the current timer reset illusion and any exposed Wild/Tournament paths during root integration.
- [ ] Run `flutter test test/features/game/domain/bot_player_test.dart test/features/game/presentation/local_game_controller_test.dart` and the repository suite. Inspect the seeded comparison and profile Hard on a representative Android device before accepting its search budget.

### Task 7: Durable resume, settings and real history

**Files:** Create `lib/features/game/data/repositories/local_match_store.dart`, `lib/features/game/domain/models/{local_match_record,match_summary}.dart`, and store/history tests under `test/features/game/data/`. Modify `lib/app/app_settings_provider.dart`, `lib/features/settings/presentation/screens/settings_screen.dart`, `lib/features/stats/presentation/screens/stats_screen.dart`, and local session hooks. Orchestrator adds Home Resume and connects an optional owner-authenticated online result stream.

- [ ] Use mock preferences and restart the scoped providers in tests. Assert the saved board, forced destination, last move, options, remaining local time, history and sound/haptic settings reconstruct correctly. Corrupt one stored record and assert the app goes to a safe empty state with usable navigation. Apply a completion twice and assert one summary. Assert empty history has no fake match rows, local history loads without a guest UID, and completed matches appear once after a repeated online snapshot. Confirm expected failures.
- [ ] Implement `LocalMatchStore.loadActive`, `saveActive`, `finish` and `loadHistory`. Serialize local writes and make finish idempotent across interrupted saves. Store only confirmed transitions; resume pending bot turns by scheduling a new guarded search. Persist the existing settings, add separate haptics and combined motion-policy handling, and show honest empty, offline and error states in history. Keep navigation usable if stored data cannot be read.
- [ ] Run `flutter test test/features/game/data` and the widget history tests. Play or seed a match, kill the app after a move and again after a finish, and verify the expected resume or history state on-device without network access.

### Task 8: Adaptive board, motion and tutorial

**Files:** Modify shared `lib/features/game/presentation/widgets/{meta_board,small_board,cell}.dart` and match presentation in `lib/features/game/presentation/screens/game_screen.dart` and room screens. Add `lib/features/onboarding/presentation/screens/tutorial_screen.dart` and adaptive/semantics/tutorial tests in `test/features/game/presentation/` and `test/features/onboarding/`. Orchestrator adds `How to Play` to Home and bypasses the timed welcome slides on initial launch and invites.

- [ ] Widget-test compact 320×568 and tablet 1024×768 logical layouts, landscape, and text scale 2.0. Assert the turn, legal destination and results stay usable, the focused board exposes larger touch targets and a return to overview, and closed boards are never playable. Verify semantics label position, mark and playability. Assert reduced motion skips the movement/celebration and that a jump over multiple revisions renders the latest board without replay. Tutorial tests prove both forced destination and closed-board free choice. Run new tests for expected failures.
- [ ] Fit a square board to available space and use side controls on wide screens. Allow a focused three-by-three board when cells in the overview are too small to select comfortably. Keep shape and contrast cues for legal boards and animate confirmed marks, destination hints and local/match wins with distinct emphasis. Gate sound and haptics independently and apply preferences to confirmed effects. Use the real board and rules for the short replayable tutorial. After tutorial dismissal, preserve the current route or return to Home according to entry point.
- [ ] Run the widget suites. With the workspace device tools, check compact and standard phones, tablet portrait and landscape, VoiceOver/TalkBack, large text, reduced motion and a lower-end Android profile. Capture visual and frame evidence for normal play, completed boards, wins, rematch and late arrival to a newer state.
