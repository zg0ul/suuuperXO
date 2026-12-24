# Analytics events

Every event goes through `AppAnalytics` (`lib/core/telemetry/app_analytics.dart`). Features never import Firebase Analytics. Tests use `test/support/recording_analytics.dart`, which records one readable line per event.

Rules:

- **No personal data.** No names, uids, room codes, invite links, free text or board histories. Counts and enums only.
- **Never blocks play** (Invariant 4): logging is fire-and-forget and failures are only printed. Events fired before Firebase finishes initialising are dropped.
- **One event per fact.** A match logs one `match_start` and exactly one of `match_end` / `match_abandon`. Online events are keyed to what the server confirmed (the room snapshot), not to button taps.
- Firebase parameter limits: booleans are sent as `0`/`1`; `null` parameters are dropped. Names are `snake_case`, ≤ 40 characters.
- Event and parameter names are permanent. Add new ones; don't rename.

## Shared match parameters

Sent on `match_start`, `match_end`, `match_abandon`, `rematch_vote` (`AnalyticsMatch.params`).

| Parameter | Values |
|---|---|
| `variant` | `classic`, `reset_rush` (`GameVariant.wire`) |
| `time_control` | `untimed`, `turn_15` (`TimeControl.wire`) |
| `opponent` | `same_device`, `bot`, `online` |
| `match_type` | `casual`, `private`, `practice` |
| `difficulty` | `easy`, `medium`, `hard`, `impossible` (bot only) |

## Events

| Event | When | Extra parameters |
|---|---|---|
| `match_start` | A match begins (local start, rematch, first online snapshot of a new match) | `rematch` 0/1 |
| `match_end` | A match finishes | `outcome` (`win`/`loss`/`draw` from the player's view; `x_won`/`o_won` on same device), `moves`, `reason` (`board_win`, `majority`, `most_boards`, `draw`, `timeout`, `resign`), `duration_s`, `resets` (Reset Rush only), `boards_won`, `boards_lost` |
| `match_abandon` | A started local match (same device or bot) with at least one move is left or restarted before it ends | `moves` |
| `rematch_vote` | The player votes in an online room | `accept` 0/1 |
| `room_created` | A private room is created | `variant`, `time_control` |
| `room_joined` | The player joins a room | — |
| `invite_shared` | The share sheet for an invite is opened | — |
| `onboarding_complete` | First-launch onboarding finished | — |
| `practice_complete` | Coached practice game finished | — |
| `puzzle_start` | A daily puzzle is opened (once per visit to a day) | `win_in`, `today` 0/1 |
| `puzzle_solved` | A daily puzzle is solved for the first time (never again for that day, even after a hinted solve) | `win_in`, `today` 0/1, `hinted` 0/1 |
| `achievement_unlocked` | An achievement unlocks | `achievement` (id) |
| `level_up` | The player reaches a new level (one event per level when a reward crosses several) | `level` |
| `cosmetic_equipped` | A cosmetic is equipped | `category`, `item` (id) |
| `cosmetic_unlocked` | A cosmetic becomes owned through progression | `item`, `source` (`level`, `achievement`, `coins`); items unlocked by match count are not logged |
| `ad_shown` | An interstitial was shown (between matches only) | — |
| `store_viewed` | The Locker's store cards (or the pack offer sheet) were shown, on builds that have a store | — |
| `purchase_started` | The player tapped Buy and the store sheet opened | `product` (`remove_ads`, `supporter_pack`) |
| `purchase_completed` | The store confirmed the purchase | `product` |
| `purchase_failed` | The purchase failed (not when the player cancelled) | `product`, `reason` (a RevenueCat error code name such as `networkError`, or `product_unavailable`, `store_unavailable`, `unknown`) |
| `restore_completed` | Restore purchases finished without an error | `restored` 0/1 (the store reported an entitlement) |

## Questions these answer

**Is Reset Rush better than Classic?** Compare by `variant`:

- *More matches:* `match_end` count per active user per day.
- *More rematches:* `match_start` with `rematch=1` ÷ `match_end` (local); `rematch_vote` `accept=1` rate (online).
- *Finishing:* `match_abandon` ÷ `match_start`.
- *Length and pacing:* `duration_s` and `moves` distributions; `resets` per match.
- *Fairness:* share of `reason=majority` / `most_boards`; `boards_won - boards_lost` spread on wins (snowballing).
- *Bot difficulty:* win rate by `difficulty` and `variant`; if Reset Rush wins against Hard are much higher than in Classic, the bot needs tuning.

**Progression health:** `level_up` by level and days since install; `achievement_unlocked` share per id (dead achievements); `cosmetic_unlocked` by `source`.

**Puzzles:** `puzzle_solved` ÷ `puzzle_start`, `hinted` share, `today` share.

## Setup

Analytics is only processed once Google Analytics is linked to each Firebase project (console, owner action). Use Firebase DebugView with `-FIRDebugEnabled` / `adb shell setprop debug.firebase.analytics.app <id>` to verify on a device.
