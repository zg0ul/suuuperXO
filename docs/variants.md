# Game variants

How suuuperXO separates *what game is played* from *how it is played*, the Reset Rush rules and why they are what they are, and the variants we may add later.

## The four axes

A match is described by four independent choices (`lib/features/game/domain/match/`):

| Axis | Type | Values today | Who decides |
|---|---|---|---|
| Variant | `GameVariant` | `classic`, `reset_rush` | Rules (`GameRepository`, `game_rules.ts`) |
| Time control | `TimeControl` | untimed, 15 s per turn (`turn_15`); 30/60 s allowed by the type, not offered | Game screen timer offline, `deadlines.ts` online |
| Opponent | `OpponentKind` | same device, bot, online | Setup / Play together |
| Match type | `MatchType` | casual, private, practice; ranked later | Who started it |

Only the **variant** changes rules. Time control, opponent and match type never reach `GameRepository`. That keeps the rules pure, deterministic and testable in isolation, and lets any variant run with any clock against any opponent.

### Where a variant is spelled out

- **Wire name** (`GameVariant.wire`, `knownVariants` in TS): stored in Firestore, analytics and match history. Never rename one.
- **Rules:** `lib/features/game/data/repositories/game_repository.dart` and `functions/src/game_rules.ts` must agree (Invariant 2). `test/fixtures/game_rules.json` holds shared cases, run by `rules_parity_test.dart` and `functions/test/game_rules.test.ts`.
- **Bot:** the compact `Position` in `lib/features/game/domain/bot/bot_engine.dart` mirrors the rules; `bot_engine_test.dart` checks it against `GameRepository` on random games of every variant.
- **Copy:** `lib/features/game/presentation/variant_copy.dart` and the ARB files.

### Unknown variants are never Classic

`GameVariant.fromWire` returns `null` for a name it doesn't know (absent means Classic, for data written before variants). Every reader treats `null` as "this app is too old":

- Match history skips that one entry (`MatchHistoryStore`), never the list.
- A room snapshot with an unknown variant shows an update message instead of a board.
- `applyMove` on the server returns `null` (illegal) for an unknown variant.
- The server refuses to show or join a room whose variant the client didn't declare in `supportedVariants` (absent means `['classic']`, i.e. every build before variants), with `unsupported_variant`; the app asks the player to update. A guest already seated gets back in regardless.
- Online results under `players/{uid}/results` carry `variant` only when it is not Classic; the Stats sync skips a result whose variant it doesn't know and keeps the rest.
- `createRoom` refuses a name the server doesn't know (`unknown_variant`) and echoes the variant it applied. A server from before variants echoes nothing and would open a Classic room, so the app closes that room and reports the mode as unavailable instead.

The Classic board wire is byte-for-byte what it was before variants, so older clients and existing rooms keep working. Reset Rush boards add `variant`, `moves`, `resets` and `decidedBy`.

## Reset Rush

> Capture a board, wipe the rest.

1. Play as Classic until a move captures a small board.
2. If that capture doesn't end the game, every board that is still open **or tied** is cleared. Captured boards stay.
3. After a wipe the opponent may play in any open board (free routing). Normal routing resumes after that move.
4. Win with three captured boards in a line, **or** with five captured boards (majority).
5. If no board is left open, more captured boards wins; equal is a draw.

Details that matter:

- A capture that ends the game clears nothing, so the final board stays readable.
- A tied board closes as in Classic and does not trigger a wipe. It reopens at the next capture's wipe.
- Being routed to a closed board means a free move, as in Classic.
- The wipe happens *before* the game is judged "no open boards", so a capture never ends the game just because the only other boards were tied.
- `GameState.moveCount` counts moves and `resets` counts wipes. Never count marks in Reset Rush: they get wiped.
- `ResetRushRules` has two options, kept for tuning and future events: `routing` (`free` default, or `forced` to the cell's board) and `majority` (5, or `null` for none).

### How a wipe looks

About 0.9 s, and never in the way: the board already shows the wiped state and takes the next move while the effect plays.

1. The small board's line draws and its big mark lands, as in Classic.
2. A shockwave in the capturer's colour leaves the captured board as the mark lands, with a heavy haptic and the `reset` sound.
3. Wiped marks dissolve (shrink, fade, blown outward) as the wave reaches them; captured boards stay.
4. Cleared boards dip and settle back; the free-move line says the boards were wiped and the next move may go anywhere.

Timing lives in `ResetTiming` (`game/presentation/feedback/reset_effect.dart`). Reduced motion shows the wiped board at once and keeps the haptic, the sound and a screen reader announcement. Tune by feel on a phone; `SCREENS=1 flutter test test/screens/reset_rush_screens_test.dart` writes frames of the effect to `build/screens/`.

### Why these rules (termination analysis, 2026-12)

Simulated with a greedy policy (take a capture, block one, else random) and a random policy, 20,000 games each, in Python against the same rules.

| | Classic | Reset Rush, no majority | Reset Rush, majority 5 (chosen) |
|---|---|---|---|
| Mean moves (greedy) | 42.5 | ~93 (p90 118, p99 137) | ~91 |
| Mean moves (random) | 59 | ~153 | not measured |
| Draws (greedy) | — | ~3% | ~3% |
| First capturer wins | 45% | 61% | — |
| Win after trailing 0–2 | 27% | 22% | — |

What we learned:

- **Repeated positions are impossible.** Captured boards only grow, and between two captures marks only grow. Every game ends; no repetition rule needed.
- **Length** is the cost: roughly twice Classic. The majority rule removes the longest tail (games where five or six boards are captured with no line) and turns those into decisive wins instead of "closed boards" endings.
- **A move cap was rejected.** A 100-move cap pushed draws to ~10%: worse than a slightly long game.
- **Free vs forced routing** after a wipe made no measurable difference to length or fairness. Free is easier to explain and gives the wiped player agency, so it's the default.
- **Snowballing:** the first capture is worth more than in Classic (61% vs 45%), and comebacks from 0–2 are a bit rarer (22% vs 27%). Acceptable for a party mode; watch it in playtests and analytics (`boards_won`/`boards_lost`, `resets`, `reason` on `match_end`). Levers if it feels too swingy: majority 4, or `forced` routing.

### Bot

The MCTS bot plays Reset Rush through the same `Position` rules, so its moves are always legal and it sees wipes coming.

Measured 2026-12-14 (bot vs bot, alternating first move, on a heavily loaded desktop):

| Pairing | Classic | Reset Rush |
|---|---|---|
| Hard vs Medium | 21–0, 3 draws (24 games) | 23–0, 1 draw (24 games) |
| Impossible vs Hard | — | 9–3 (12 games) |
| Medium vs Easy | — | 40–0 (40 games) |

The difficulty ladder holds. A Reset Rush playout is about 2.5× longer (149 vs 59 moves) and ~3× slower, so Easy, Medium and Hard still finish their fixed iteration counts, while Impossible, which is limited by time, searches about a third as much as in Classic. If playtesters find Impossible soft in Reset Rush, the first lever is capture-aware playouts (see [ai-arena.md](ai-arena.md)), not a longer think time.

## Future variants (not built)

Ideas only; each needs a design pass, simulation and parity fixtures before code. Ordered by how much existing machinery they reuse.

| Variant | Idea | Technical implications |
|---|---|---|
| **Vanishing XO** | Each player keeps only their last N marks per small board; older ones fade. | Board needs mark age; wire grows a per-cell move index. Repetition *is* possible: needs a cap or repetition rule. Strong bot fit. |
| **Reverse XO** | Capturing three boards in a line loses. | Pure rule flip in judge; same wire. Bot evaluation sign flips. Cheapest to build. Simulate draw rate first. |
| **Conquest** | Captured boards can be re-captured by a line over a captured board's marks. | Boards need marks kept after capture (today the overlay hides them); status can go won → won-by-other. Wire change. |
| **Shockwave** | A capture clears only the *adjacent* boards. | Small change to Reset Rush's wipe (neighbour set). Reuses all Reset Rush FX. Good second event mode. |
| **Wildcard** | Once per game each player may place in any board. | Per-player one-shot flag in state and wire; UI for arming it; bot must consider it (branching factor ×9 once). |
| **Sabotage** | Once per game each player may erase one opponent mark in an open board. | New move type (command shape changes, server validation, receipts). Biggest change: touches `submitMove`, optimistic rollback, the bot's move generator. |

Shipping model: no permanent matchmaking queue per variant (queues would split a small player base). Variants live in private rooms, bot play and same-device play; a rotating **weekly Arcade event** can feature one variant at a time later (see roadmap).

### Adding a variant: checklist

1. Add the enum value with a new, permanent wire name (Dart `GameVariant`, TS `knownVariants`).
2. Implement rules in both `game_repository.dart` and `game_rules.ts`; add fixtures; extend `Position`.
3. Random-game simulation test (`reset_rush_rules_test.dart` is the template): legality, termination, invariants.
4. Copy (name, tagline, rules card) in EN and AR; Arcade card and `VariantPreview`.
5. Server `supportedVariants` gate works automatically from the enum; deploy Functions before the client ships.
6. Analytics need nothing new: `variant` is on every match event.
