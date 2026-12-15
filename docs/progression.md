# Progression

XP and levels, coins, achievements, and the Locker items they unlock. Everything lives in `lib/features/progression/` and is stored only on the phone. The numbers are in one file, `domain/economy.dart`; change this page with it.

## Economy

XP and coins for one finished match. Classic and Reset Rush pay the same, so comparing the variants in analytics is not skewed by rewards.

| Opponent | Win | Draw | Loss | Coins (win / draw / loss) |
|---|---|---|---|---|
| Same device | 10 | 10 | 10 | none |
| Bot | 30 | 18 | 12 | 10 / 5 / 2 |
| Online (private room) | 40 | 24 | 16 | 12 / 6 / 3 |

Bot rewards, XP and coins alike, are multiplied by the difficulty and rounded: Easy ×0.5, Medium ×1.0, Hard ×1.3, Impossible ×1.6. A Hard win pays 39 XP and 13 coins; an Impossible loss 19 XP and 3 coins.

| Daily puzzle | XP | Coins |
|---|---|---|
| Today's, no hint | 25 | 8 |
| Today's, after a hint | 10 | 0 |
| An earlier day's | 5 | 0 |

Achievements pay their own bonus once (table below). Practice and the coached onboarding game pay nothing.

**Coin prices** of Locker items follow rarity: common 150, rare 400, epic 900, legendary 2,000. An item sold for coins has `unlock: Coins(price)` in the catalog, and the cosmetics test checks that the price matches its rarity. Coins only buy looks: no item changes how the game plays, there are no loot boxes, and coins cannot be bought with money.

### Anti-farming

- **Same device pays 10 XP and no coins**, and counts toward no achievement: two people passing one phone could otherwise farm anything.
- **A match under 10 moves pays nothing** and counts toward nothing (wins, achievements). Only a resignation or a timeout ends a match that early; a real board win needs at least 17 moves. It is still written to the ledger, so finishing it again does not pay later.
- **Coins only for the first 15 coin-paying matches of each local day.** XP keeps flowing, and the summary says the cap was reached. Matches that never pay coins (same device, too short) do not use up the 15.

## Levels

XP to go from level L to L+1 is `min(100 + 30·(L−1), 600)`.

| Level | Total XP | About (Medium bot wins at 30 XP) |
|---|---|---|
| 2 | 100 | 4 |
| 3 | 230 | 8 |
| 5 | 580 | 20 |
| 10 | 1,980 | 66 |
| 20 | 6,980 | 233 |

From level 18 on, every level costs 600 XP. Level is a measure of time played, not skill: it is separate from any future competitive rating.

## Achievements

| Id | Condition | XP / coins |
|---|---|---|
| `first_victory` | Win any match against the bot or online | 20 / 20 |
| `five_wins` | 5 rewarded wins, bot or online (progress x/5) | 50 / 50 |
| `giant_slayer` | Beat the Impossible bot | 100 / 100 |
| `center_stage` | Capture the center board and win | 20 / 10 |
| `comeback` | Win after the opponent held 2 captured boards while you held none | 60 / 60 |
| `rush_winner` | Win a Reset Rush match, bot or online | 30 / 30 |
| `puzzle_week` | Solve 7 daily puzzles without a hint, any days (progress x/7) | 70 / 70 |
| `friend_win` | Win an online private match | 30 / 30 |
| `flawless` | Win without losing a single board | 50 / 50 |

Achievements are judged on `MatchFacts` (`domain/match_facts.dart`): variant, opponent, bot level, outcome from the player's side, move count, who owns each board at the end, and the order of captures. Captured boards never change hands, in Reset Rush too, so the final board answers `center_stage` and `flawless`. Only `comeback` needs the order:

- **Local games** replay the move history through `GameRepository` (`application/match_facts_builder.dart`), so the order is always known.
- **Online rooms** follow the server's snapshots with a `CaptureTracker`. If the room was opened after a capture had happened, or two captures arrive in one snapshot, the order is unknown and `comeback` is skipped, never guessed.
- **Synced online results** (matches that ended while the app was closed) carry no board, so only `first_victory`, `five_wins`, `rush_winner` and `friend_win` can unlock from them.

### Adding an achievement

1. Add an `AchievementDefinition` to `achievementCatalog` in `domain/achievements.dart` with a new, permanent id: a `MatchRule` (a test on `MatchFacts`) or a `CountRule` (a counter and a target). A new counter needs a field in `ProgressionState`, the store and `ProgressionEngine`.
2. Add its name and description to `app_en.arb` and `app_ar.arb`, and to `presentation/achievement_copy.dart`.
3. Add true and false cases to `test/features/progression/progression_engine_test.dart`, and a row to the table above.
4. An achievement that depends on something only some sources observe must treat "unknown" as "not earned".

Players who already meet the condition unlock it on their next qualifying event; nothing is granted retroactively.

## Locker unlocks

`LocalEntitlements` owns an item when its condition is met: `MatchesCompleted` from Stats, `Level` and `Achievement` from progression, or the item is in the purchased set (`Coins`). Today Doodle symbols unlock at level 3, the Neon Arcade board with `rush_winner`, and Obsidian Gold (epic) costs 900 coins. Anyone who had one of these equipped before they were gated keeps it: `grandfatheredCosmeticsProvider` records the equipped items once, on the first launch that knows progression.

### What unlocks when

Earning is paced against the level table above (about 4 Medium-bot wins per level at the start, 20 wins to reach level 5). A match counts toward `MatchesCompleted` however it ends, win or lose.

| Item | Kind | Unlock | Roughly |
|---|---|---|---|
| Sunset | board | Level 4 | 13 Medium wins |
| Zig | mascot | Level 5 | 20 Medium wins |
| Brush | symbol style | Level 7 | about 35 Medium wins |
| Candy Pop | board | Complete 30 matches | a few evenings of play |
| Splash | placement effect | 150 coins (common) | 15 bot wins, about one daily cap |
| Puff | mascot | 400 coins (rare) | about 40 bot wins |
| Ocean Deep | board | 400 coins (rare) | about 40 bot wins |
| Lava | board | 900 coins (epic) | about 90 bot wins |

Level rewards arrive first and the coin items follow, so a new player has something to aim for each session: Sunset within the first week, then Zig and Candy Pop, with coins saving up for Puff, Ocean Deep or Lava.

### The Supporter Pack

Six legendary items are sold only inside the $5.99 Supporter Pack (`unlock: Purchase(StoreIds.supporterPack)`, never coins): the **Crown** mascot, the **Aurora** and **Synthwave** boards, the **Gilded** symbol style, the **Sparkle** placement effect and the **Fireworks** victory celebration. Nothing earned or bought with coins changes: a player who never pays loses nothing, and no item changes how the game plays.

- Until the store grants the entitlement, these items are locked in the Locker and fully previewable, like every other locked item. `LocalEntitlements` does not know about purchases yet; the store feature owns that.
- Victory celebrations are now equippable: the Locker's Effects tab lists them beside the placement effects. Confetti stays the free default, so a Fireworks owner can always switch back.
- The three newest mascots (Zig, Puff, Crown) do not wear their own colour on the Default Dark board. That board lets Exo, Ola and Bloo keep theirs because the colour-blind pairing test covers every pair of them, and the colours that stay apart for all four kinds of colour vision next to teal, pink and periwinkle are used up. Newer mascots wear the board's teal and pink like they do on every other board, and show their own colour in the Locker and on Home (`CharacterDefinition.keepsColorOnBoard`).

Buying is `ProgressionController.buy`: the coins and the item change in one state and one write, or nothing changes.

## Trust and the ledger

Every reward is applied once per event id:

| Event | Id | Kept |
|---|---|---|
| A finished match | `match:<matchId>` | 30 days, at most 2,000; older matches are refused |
| A daily puzzle | `puzzle:<yyyy-mm-dd>` | Always (one per calendar day) |
| An achievement | `achievement:<id>` | Always (the unlocked set) |

Local matches use the id `GameController` makes for every game (bot games store it in Stats too); online matches use the server's match id, so a rematch, which gets a new id, pays again while re-emitted snapshots, cached snapshots, reconnects, reopening the room and the synced result doc do not.

**Online rewards come only from outcomes the server decided**: the finished `RoomMatch` in a server snapshot (never this phone's unconfirmed move), or the player's result doc synced into Stats. Expired matches pay nothing.

Each match entry and achievement is marked `offline` (decided on this phone: bot, same device, puzzles) or `verified_online` (decided by the server). Today both are trusted the same.

**A server-side ledger is required before coins can ever be bought, gifted or traded.** Everything above runs on the phone: a modified app, an edited backup or a changed clock can grant any balance, and the 30-day window and daily cap rely on the phone's clock. That is acceptable while coins buy only cosmetics for the player who earned them. The moment coins have money value or move between players, forged balances become theft or fraud, so rewards and purchases would have to be applied by Cloud Functions (online results already are decided there), with the local store reduced to a cache. The trust marks exist so `verified_online` rewards could be reconciled into such a ledger.

## Failure and offline

Progression never blocks or breaks a match (invariant 4). Rewards are applied after the result is recorded, outside the move path; every entry point catches and logs its failures and returns nothing. Storage is one JSON value (`progression_v1`, `data/progression_store.dart`) written in the background; a corrupt field falls back to empty on its own, and a value that cannot be read at all starts fresh. Nothing touches the network, so offline play is unaffected (invariant 3).

## Reward summary

`RewardSummaryView` shows what an event paid on the result screen (local and online) and on a solved puzzle: XP filling the level bar with a level-up moment, coins, unlocked achievements and Locker items, or a note when the match was too short or the coin cap was reached. It appears only when the reward is known (online: when the server-finished match arrives), takes no input, and grows in above the buttons without moving them. With reduced motion it shows the final values at once. A level-up or unlock gives one haptic.

A rewarded-ad coin doubler is sketched behind `Economy.rewardedDoublerEnabled`, which is off; no ad code exists for it outside `features/ads/`.
