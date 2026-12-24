# Architecture

How suuuperXO fits together, and the rules that keep it that way. For the illustrated version, open [how-it-works.html](how-it-works.html) in a browser.

## The system

```mermaid
flowchart LR
  subgraph Phone["Phone (Flutter)"]
    UI[Screens] --> Ctrl[Controllers]
    Ctrl --> Rules[Game rules + bot]
    Ctrl --> Local[(Local storage)]
    Ctrl --> Client[Room client]
  end
  Client -- "commands" --> Fn[Cloud Functions]
  Fn -- "validated writes" --> DB[(Firestore)]
  DB -- "live snapshots" --> Client
  Auth[Firebase Auth<br/>guest identity] -.-> Client
```

There are two ways to play. They share the board widgets, not the source of truth.

| | Local and bot | Online room |
|---|---|---|
| Who decides a move is legal | Dart rules on the phone | TypeScript rules on the server |
| Controller | `GameController` | `RoomController` |
| Needs a network | No | Yes |
| History | Saved locally (bot games only) | Server result, copied into local history |

## Layers inside a feature

```mermaid
flowchart TD
  P["presentation<br/>screens, widgets"] --> A["application<br/>providers, controllers"]
  P --> D
  A --> D["domain<br/>models, rules, interfaces"]
  A --> X["data<br/>Firebase, storage"]
  X --> D
```

Arrows mean "may import". `domain` imports nothing but other `domain` code, so rules can be tested without a phone, and a backend can be replaced without touching a screen.

`RoomClient` shows why: the interface is in `rooms/domain`, `FirebaseRoomClient` in `rooms/data` implements it, and tests use a fake. Online clients route dev and staging to `suuuperxo-dev` and prod to `suuuperxo`; missing or unknown flavors fail instead of falling back. Offline play does not depend on Firebase.

**App Check.** When a player first goes online, `FirebaseRoomClient` activates Firebase App Check, so its calls carry a token showing they came from the real app whenever one can be issued. iOS uses DeviceCheck, Android uses Play Integrity, and debug builds use the debug providers. We chose DeviceCheck over App Attest because App Attest needs a new entitlement and a regenerated manual provisioning profile, which would break the upload pipeline. Server enforcement is off for now: the tokens are only sent. It turns on after old builds age out and the apps are registered in the Firebase console. A failed activation is logged and online play continues without a token. Offline play never activates it.

| Rule name | Meaning |
|---|---|
| `domain_is_pure` | No Flutter, Firebase, storage or outer layers in `domain` |
| `presentation_no_data` | UI goes through `application` |
| `application_no_presentation` | Logic never depends on UI |
| `data_no_ui` | Data sources never depend on logic or UI |
| `no_foreign_screens` | Features do not import each other's screens |
| `features_no_router` | Features use route contracts, not the router |
| `core_is_independent` | `core` depends on nothing above it |
| `shared_no_features` | `shared` widgets know no feature |
| `feature_layers` | Every feature file sits in one of the four layers |
| `firebase_in_data_only` | Firebase SDKs stay in `data/` and `core/telemetry/` |
| `ads_sdk_in_ads_only` | The AdMob SDK stays in `features/ads/` |
| `purchases_sdk_in_store_data_only` | The RevenueCat SDK stays in `features/store/data/` |

`tool/check_architecture.dart` enforces these. Fifteen older violations are listed there as `knownExceptions`. The check also fails when an entry goes stale, so the list can only shrink.

## An online move

```mermaid
sequenceDiagram
  participant A as Player A
  participant F as Cloud Function
  participant D as Firestore
  participant B as Player B
  A->>F: submitMove(commandId, expectedVersion, board, cell)
  F->>D: transaction: read room and receipt
  Note over F: Member? Repeated command? Playing?<br/>Right version? Their turn? In time? Legal?
  F->>D: write room (version + 1) and receipt
  F-->>A: receipt
  D-->>A: new snapshot
  D-->>B: new snapshot
```

- **Your own move appears at once.** `RoomController` draws it with the Dart rules while the command is on its way, and takes it back if the server refuses. If the reply is lost, it stays on the board next to Retry.
- **Only the server decides.** The opponent sees a move, and a match ends, only when a snapshot says so.
- **`commandId` makes retries safe.** If the reply is lost, the app resends the same ID and gets the original receipt.
- **`expectedVersion` rejects stale moves** from a phone that missed an update.

## Room lifecycle

```mermaid
stateDiagram-v2
  [*] --> waiting: createRoom
  waiting --> playing: guest joined, host starts
  waiting --> closed: leave, or 24 h
  playing --> finished: win, draw, resign, timeout
  playing --> finished: Classic, idle 24 h (expired)
  finished --> playing: both vote rematch (marks swap)
  finished --> closed: leave, or 24 h
  closed --> [*]: purged 24 h later
```

A room plays one variant for its whole life, chosen by the host in `createRoom` and stored as `variant` on the room and its invite (absent on older rooms, which are Classic). `startMatch` and every rematch build the board with `initialBoard(variant)`, and `submitMove` reports a Reset Rush win by majority or by most boards as outcome `majority` or `most_boards`. Because an app from before variants would read a Reset Rush board as Classic, `previewRoom` and `joinRoom` take the caller's `supportedVariants` and refuse any other variant with `unsupported_variant`; apps that send no list are treated as Classic-only. Only a new seat is checked, so a seated guest always gets back in. The Functions must be deployed before an app that offers Reset Rush ships: an older server ignores `variant`, so the app checks that `createRoom` echoed it and otherwise closes the Classic room it got and says the mode is unavailable online.

Speed turns (15, 30 or 60 s) have three guards: `submitMove` rejects late moves, a Cloud Task ends the match at the deadline, and a one-minute sweep catches anything missed.

`dueAtMs` is the next time the server must act on a room, and that sweep reads it. Closing a room sets it to 24 hours later (`closedRoomRetentionMs`); when it passes, `purgeRoom` deletes the room, its invite (if the code still points at it) and every receipt for it. The delay keeps receipts for retries and the result readable. A phone watching a purged room gets `permission-denied`, because the rules check members; the app shows the room as closed and drops it from Resume.

In production, the twelve gameplay and timer Functions use a dedicated game runtime identity. Its deadline permissions are scoped to the task queue and the timer services; the queue invoker is declared in `deadlines.ts` so a deployment retains the grants. The separate `capBilling` Function uses its own billing-cutoff identity. The production Firestore Native database and Functions are in `europe-west1`; dev and staging retain their existing runtime configuration. See [production backend and cost control](environments.md#production-backend-and-cost-control) for the budget and recovery procedure.

## Player colours

A mark carries two facts, and each has its own signal:

| Question | Signal |
|---|---|
| X or O? | **Shape.** The real mark sits beside each player's name. |
| Yours or theirs? | **Colour.** A mascot and its marks always share one colour. |

A rematch swaps the shapes and never the colours. `matchColors` in `cosmetics/application` is the only place that decides them:

- The default board lets each mascot wear its own colour. If both players picked the same one, the other player's wears its `rivalColor`, so yours never changes. Only Exo, Ola and Bloo do this: there is no room left for a fourth colour that stays apart from the others for every kind of colour vision. A mascot with `keepsColorOnBoard: false` (Zig, Puff, Crown), or one this build does not know, makes both players fall back to the theme's two colours.
- Every other theme dresses both players: its first colour is yours, its second theirs.

`MatchSurface` paints the match screen in the theme's `screen` colour. On a light screen it also marks the subtree with `LightSurface` from `shared/widgets`, so a disabled `StickerButton` turns pale instead of the dark navy that is meant for the app's dark surfaces.

Local matches, the practice game and the Locker read the default providers, where you are X against the stand-in mascot. Online rooms and invitations wrap their screens in `MatchColorsScope` with the real pair. A mascot travels with `createRoom` and `joinRoom`. The server checks only the shape of its ID, so a new mascot needs no deploy, and a phone that does not know an ID shows the stand-in.

Cosmetics that play (placement effects in `PlacementEffect`, victory celebrations in `VictoryCelebration`) live in `cosmetics/presentation/widgets`. The result screen draws the equipped celebration (`equippedVictoryProvider`), confetti by default. Both skip their motion when the system asks for reduced motion. Items sold in the Supporter Pack have `unlock: Purchase(...)`; see `docs/progression.md`.

`match_colors_test.dart` checks every theme with every two mascots: 3:1 contrast on every layer, and enough distance for normal and colour-blind vision. A new theme or mascot must pass it.

## Invite links

```mermaid
sequenceDiagram
  participant H as Host
  participant G as Friend's phone
  participant W as Website
  participant F as Cloud Function
  H->>G: shares https://suuuperxo.zg0ul.com/join/CODE
  alt app installed
    G->>G: the system opens the app on the join screen, above Home
    G->>F: previewRoom(code, supportedVariants)
    F-->>G: timer and variant, or unsupported_variant
    G->>F: joinRoom(code, supportedVariants), after a tap on Join
  else not installed
    G->>W: opens the same link as a page
    W-->>G: shows the code and how to get the game
  end
```

| Flavor | Link | Opens |
|---|---|---|
| prod | `/join/CODE` | suuuperXO |
| staging | `/staging/join/CODE` | suuuperXO Staging |
| dev | `/dev/join/CODE` | suuuperXO Dev |

- **Opening a link never joins by itself.** The friend sees the invitation first and taps Join.
- **The path is the contract.** It appears in `rooms/domain/invite_link.dart`, `android/app/build.gradle.kts`, `ios/Runner/Runner.entitlements` and `website/`. `test/features/rooms/invite_link_test.dart` fails when they disagree.
- **The website proves the app may open the link** through `/.well-known/apple-app-site-association` and `/.well-known/assetlinks.json`. A new signing key must be added there first.

## Navigation

- **Tabs switch with `go`; everything above them uses `push` and `pop`.** Setup, rooms and item pages open over the tabs, so Back slides back.
- **A match replaces the screen that started it** (`pushReplacement`), so leaving it never returns to a finished setup.
- **Four tabs** (`NavTab` in `shared/nav_tab.dart`): Play (`/home`), Puzzles (`/puzzles`), Locker (`/locker`) and Me (`/me`: level, achievements and results). The mode list (`/modes`) and Settings (`/settings`, from the gear on Me) are pushed over them.
- **Every game starts on Play** (`HomeScreen`): today's puzzle, the picked mode, then `PlayActions` (bot, friend online, two players on one phone). The mode list edits the same pick (`playSelectionProvider` in `app/play_selection.dart`, kept in memory). A new mode is a card in that list, not another tab. When height is short (the ad banner, a small phone), the logo and mascots shrink so the buttons stay above the navbar.
- **Tabs run behind the bar.** `NavShell` sets `extendBody`, so the bar's height reaches a tab as bottom `MediaQuery` padding. A tab uses `SafeArea(bottom: false)` and adds that padding to its scroll view. `TabHeader` is the top row of every tab, so the coins never move.
- **`go('/home')` is for leaving a whole flow.** The Play tab is always underneath, so it also animates as Back. Invite links are redirected below `/home` for this reason.
- **The ad banner lies over the pages** (`AdBannerFrame` around the navigator, `BannerInsets` to tell pages whether it shows). Every page keeps its own room with `BannerSpace`, which `_page` in `router.dart` puts around each route, so the page being left does not move when the next one has the ad on the other edge. Placement rules are in `docs/environments.md`, Ads.

## First launch

The splash plays the logo and mascots, then checks `onboardingDoneProvider`. A returning player goes to Home. A new player gets `WelcomeScreen` in `onboarding/`, with one question: know how to play? **Learn how to play** opens the rules; **I know how to play** goes to Home. Either choice sets the flag, so the question is asked once.

Home and Settings open **How to play** (`/how-to-play`, `HowToPlayScreen`): the four rules, each drawn on a still `MetaBoardWidget` built from a hand-made `GameState`, and a button to `/how-to-play/practice`. `PracticeGameScreen` starts a fresh `CoachedGameScreen`: a real game against the easy bot through the usual `gameControllerProvider`, where the bot waits after each of your moves until you tap **Next** (`startGame(botWaits: true)`, then `letBotPlay`), so no tip is cut short; while it waits, Undo takes your move back. Practice ends once every `CoachLesson` (a send, a move where you were sent, a finished board, a free move) has happened, or after eight of your moves, since a board may not finish for a long time: on your turn, a panel replaces the buttons with Play for real (Home) or Keep practicing, which turns the coach off and lets the bot answer by itself.

Undo in local matches is for a mis-tap: `useUndoWindow` in `game/presentation/undo_window.dart` keeps it open for 5 s after the player's own move (`GameController.playerMoves`), with a countdown on the button, and closes it after an undo until the next move. Against the bot, undoing inside the window still takes back the bot's reply too. The controller itself does not time undo. `coachNote` in `game/domain/coach.dart` turns the position and the last two moves into facts: what the move did, and where the next player may play and why. `game/presentation/coach_copy.dart` words them, and `BoardPointer` draws an arrow from the played cell to the edge of the board it sends the other side to; the arrow stops inside that board's border so it never points at one cell. Every local and online match uses the same note for its free-move line. Practice games stay out of Stats (`startGame(countsInStats: false)`): they teach, so a loss there is not a record.

## Game variants

A match is four independent choices in `features/game/domain/match/`: the **variant** (`GameVariant`: Classic, Reset Rush), the **time control** (`TimeControl`: untimed or a per-turn clock), the **opponent** (`OpponentKind`) and the **match type** (`MatchType`). Only the variant reaches the rules: `GameRepository(resetRush: ResetRushRules)` and `applyMove` in `game_rules.ts` branch on `GameState.variant` / the board's `variant`, and the bot's `Position` mirrors them. Route parameters (`SetupParams`, `GameParams`, `PlayTogetherParams`) carry variant and time control, and every match analytics event carries all four ([analytics.md](analytics.md)).

**A wipe is an effect, never a wait.** `MetaBoardWidget` compares each rendered state with the one before it (`resetEffect` in `game/presentation/feedback/reset_effect.dart`): `resets` went up, and the board that became won is where the shockwave starts. The new state, wipe included, is on the board at once and takes taps; `ResetShockwave` only draws over it (the wave and the wiped marks dissolving), the cleared boards dip and settle, and a heavy haptic and the `reset` sound land with the wave. Local, bot and online games get the same effect because it is read from the states, like the other sounds. An undo or a new match cancels it; reduced motion skips the animation but keeps the haptic, the sound and a screen reader announcement. The free-move line says the boards were wiped (`CoachNote.wiped`, `lastAfterWipe`). A player's first Reset Rush game opens with `ResetRushRulesCard` (flag `intro.resetRushRules` on the phone); the match menu reopens it. `VariantPreview` draws a looping mini board of a variant for mode cards.

Variants travel by a permanent wire name. Absent means Classic, for data written before variants; an unknown name parses as `null` and is never played or counted as Classic (match history skips that entry; a room shows an update message). The Classic board wire is unchanged, so older clients keep working; Reset Rush boards add `variant`, `moves`, `resets` and `decidedBy`. Rules, the termination analysis and future variants: [variants.md](variants.md).

## Daily puzzles

A new puzzle every day, made on the phone with no server: `generateDailyPuzzle(day)` in `puzzles/domain/daily_puzzle.dart` seeds `PuzzleRandom` (SplitMix64, written out in `puzzle_random.dart` because `dart:math`'s `Random` may change between SDKs) with `puzzleGeneratorVersion` and the date, plays sensible random openings (mostly captures), and keeps the first position where the side to move has exactly one winning move and the shortest forced win is exactly N of their moves: 2 from Monday to Thursday, 3 from Friday to Sunday. `PuzzleSolver` proves this with an exact AND-OR search that counts nodes, not time, so every phone builds the same puzzle for the same date. Colours are swapped if needed so the player is always X. Generation runs on a background isolate (`puzzleEngineProvider`); the slowest of 400 tested days took about a second on a desktop with generator 1 (2 to 3 s with generator 2, measured on a heavily loaded machine), so phones may take a few. Puzzle numbers (`puzzleNumberOf`) count calendar days in UTC, so a 23- or 25-hour daylight-saving day neither repeats nor skips a number.

`PuzzleController` judges each move with the solver (`judgeMove`): a move that still forces the win in time is kept and the solver plays the most stubborn reply; any other move is a miss, and Try again restores the start. Hint shows the winning move with `BoardPointer`; a puzzle solved after a hint does not count. Solved days and hinted days are stored on the phone (`PuzzleProgressStore`): a hinted day is never marked solved, even after leaving it and coming back, and the controller restores the hint flag when the day reopens.

**The streak counts only puzzles solved on their own day**, by the phone's clock at the winning move. A day solved later also goes in `puzzles.late_v1`: it turns green in the calendar but never repairs a streak. Days saved before that list existed count as on time.

Play shows today's puzzle as a card. The Puzzles tab (`PuzzlesScreen`) adds a calendar back to the first puzzle (`firstPuzzleDay`, 2026-12-14); a past day opens `/puzzle` with that date as `extra`. A dot stays on the tab until today's puzzle is finished, with or without a hint (`todayPuzzleDoneProvider`). `puzzleTodayProvider` moves on at midnight and when the app returns, because tabs stay built.

**Changing the generator changes every past puzzle.** Bump `puzzleGeneratorVersion` on purpose, and update the pinned days in `daily_puzzle_test.dart`, which fail on any accidental change.

## Progression

XP, levels, coins and achievements, in `features/progression/`, all on the phone. Numbers, trust model and how to add an achievement: [progression.md](progression.md).

```mermaid
flowchart LR
  GC[GameController<br/>bot, same device] -- "moves + final position" --> F[MatchFacts]
  RC[RoomController<br/>server snapshots] -- "finished RoomMatch + capture order" --> F
  Sync[online results sync] -- "server result doc" --> F
  F --> E[ProgressionEngine<br/>pure, idempotent]
  PZ[PuzzleController] -- "puzzle:day" --> E
  E --> S[(progression_v1<br/>on the phone)]
  E --> R[RewardSummaryView]
  S --> Ent[LocalEntitlements<br/>Level, Achievement, Coins]
```

- **Once per event.** `ProgressionEngine` refuses an event id it has seen (`match:<id>`, `puzzle:<day>`, `achievement:<id>`), so undo-and-finish, re-emitted or cached snapshots, reconnects and the synced result never pay twice; a rematch has a new match id.
- **Online pays only for what the server decided:** the finished match in a server snapshot, or the synced result doc. The capture order is known only when the room watched the match from before the first capture.
- **Never in the way.** Rewards are applied after Stats records the result, synchronously and off the move path; every entry point swallows and logs failures. The summary appears when the reward is known and never holds up Rematch, Play again or Home.
- **Locker.** `entitlementsProvider` combines Stats' match count with progression's level, achievements and coin purchases. Items gated after release stay owned by anyone who had them equipped (`grandfatheredCosmeticsProvider`). The preview at the top of the tab wears what you tap: an owned item is equipped at once, a locked one is only tried on (screen state, never saved), and comes off when you pick another category or leave the tab. `LockerPreviewScope` dresses the preview by overriding the cosmetics providers below it, so the rest of the app never sees a try-on. Buying and equipping go through `lockerAction` for both the preview and the item's own page.
- **Achievements screen** (`/achievements`, `AchievementsRoute`) opens from Me and from the level badge on Play; the coin balance sits on every tab.

## Sound

`Sounds` in `core/feedback/sound_effects.dart` plays short effects: placing a mark, winning a small board, a Reset Rush wipe, the last five seconds of a Speed turn, and one jingle when the result appears (win, loss or draw; same-device games play the win). Settings → Sound effects turns them off (`AppSettings.sfx`). `AudioplayersSoundPlayer` keeps a fixed set of native players per effect (2 or 3 for the quick ones), made on first use and restarted in turn, so quick moves overlap without a delay and a long game never makes more; turning Sound effects off frees them. It mixes with the player's music instead of pausing it. iOS stays quiet when the silent switch is on; Android plays the effects as game audio on the media volume. An online room plays the result jingle only for a match that ends while the room is open, not for an old result reopened later. If the plugin fails, it stops trying rather than breaking a match. Tests get `SilentSoundPlayer` from `soundPlayerProvider`; only `main.dart` installs the real player. The files in `assets/sounds/` are WAV (iOS cannot play OGG) from Kenney's CC0 packs; `LICENSE-kenney.txt` sits beside them. `reset.wav` is our own placeholder, made by `tool/make_reset_sound.dart` (see `assets/sounds/README.md`), until a designed sound replaces it.

## Languages

The app speaks English and Arabic (`lib/l10n/app_en.arb`, `app_ar.arb`). Settings → Language picks one, or Phone default; `appLanguageProvider` in `app/app_language.dart` stores the choice on the device and `main.dart` hands it to `MaterialApp.locale`. Phone default follows the phone, including its own per-app language setting: iOS lists the app because `Info.plist` has `CFBundleLocalizations`, Android 13+ because the manifest points at `res/xml/locales_config.xml`. `preferred-supported-locales: [en]` in `l10n.yaml` makes English the fallback for any other phone language. A new language edits all four places; `localization_test.dart` fails until they agree. Arabic lays the app out right to left, but the board and the `LogoWidget` wordmark keep their left-to-right layout: the coach and the rules name boards and cells by position, so "top left" must stay top left. `localization_test.dart` checks that both files have the same messages and placeholders, the fallback, and that the board is not mirrored. Arabic text uses the system font.

## What is stored

| Where | Contents | Who can read | Deleted today |
|---|---|---|---|
| `rooms/{id}` | Players, their mascots, variant, board, phase, deadlines | Its two players | 24 h after closing |
| `players/{uid}/results/{matchId}` | Finished match summary: outcome, both players' IDs, turn clock, variant (when not Classic), move count, end time | That player | When that player deletes their data; the opponent's copy loses their ID |
| `invites/{code}` | Room code lookup, host's mascot, variant and turn clock | Server only | With its room (stops working after 24 h) |
| `receipts/{uid_hash}` | Handled commands | Server only | With their room |
| `rateLimits/{uid_kind}` | Hourly attempt counters | Server only | When that player deletes their data |
| Firebase Auth user | Anonymous guest ID | Server only | When that player deletes their data |
| RevenueCat | Anonymous app user ID (its own, never the Firebase uid), purchase history, device and store info, and what each ad earned (amount, ad unit, placement, ad view ID). Contacted on every launch (to report purchases and hear about changes), and only where the build has a store key | RevenueCat | Not deleted by Delete online data: it holds no online identity. Handled on request (see the privacy page) |
| Phone storage | Settings, cosmetics, last 100 matches (with variant and turn clock), active room, days a puzzle was solved, solved late or hinted, which rules intros were seen, progression (XP, coins, achievements, items bought with coins, items kept from before they were gated, and a reward ledger: match ids from the last 30 days, rewarded puzzle days) | That phone | On uninstall, unless restored from a device backup |

Clients cannot write to Firestore at all (`firestore.rules`).

**Deleting a player's data.** Settings → Delete online data calls `deleteMyData` (`functions/src/accounts.ts`). Being signed in as that guest is the verification. It closes and purges every room the player is in (the other player sees it close), deletes their results, receipts, rate-limit counters and finally the Auth user, and removes their ID from opponents' copies of shared results. Each step tolerates a retry. A phone that never played online has no session (`FirebaseRoomClient.hasSession`), so the app reports nothing to delete without signing in. Email requests on the website cover players who no longer have the app.

Room state, invites and receipts go a day after closing, inside the promised seven days. Rooms closed before that shipped have no purge time and stay; production had none.

## Store (in-app purchases)

Two one-time products through RevenueCat: **Remove Ads** (entitlement `no_ads`) and the **Supporter Pack** (entitlements `supporter_pack` and `no_ads`, plus six pack-only cosmetics). Ids are in `features/store/domain/store_ids.dart` and match App Store Connect and the RevenueCat dashboard.

```mermaid
flowchart LR
  UI[Locker cards, Settings row] --> PC[PurchaseController]
  PC --> Repo[StoreRepository]
  Repo --> RC[RevenueCatStore]
  Repo --> UN[UnavailableStore]
  RC -- "what is owned?" --> SK[Apple's signed purchase record]
  RC -- "entitlements" --> Ent[storeEntitlementsProvider]
  Ent --> Ads[adsRemovedProvider]
  Ent --> Cos[entitlementsProvider]
```

- **`StoreRepository`** (domain) is all the app sees: entitlements and their change stream, offers with the store's own price strings, `buy`, `restore`, `recordAdRevenue` and `supportId` (the RevenueCat customer id, copied from Settings → Purchases so support can find a purchase). `buy` and `restore` return outcomes (`PurchaseSucceeded`, `PurchaseCancelled`, `PurchasePending`, `PurchaseFailed`, `StoreUnavailable`); cancelling is never shown as an error. `RevenueCatStore` is the only file that imports `purchases_flutter` (rule `purchases_sdk_in_store_data_only`).
- **No store config means no store.** `StoreConfig.forFlavor` returns a key only for iOS (dev and staging debug: RevenueCat's Test Store; prod: the App Store key). Android and dev or staging release builds have none, and an empty key is logged and treated the same: the cards and Settings row hide and `UnavailableStore` answers. It never borrows another flavor's key.
- **Apple's record decides ownership.** In an App Store build, `RevenueCatStore` asks `AppDelegate.ownedProducts` over the `suuuperxo/purchases` channel. That reads StoreKit's `Transaction.currentEntitlements`, whose signatures iOS checks on the phone, and `entitlementsForProducts` maps product ids to entitlements. RevenueCat never grants anything there: its SDK keeps its answer, and whether it was verified, in `UserDefaults`, which can be edited. It only sells, restores and keeps records, and its change listener makes the app read Apple again. After a reinstall the player is a new anonymous customer in RevenueCat; when Apple's record holds something that customer lacks, the app calls `syncPurchasesForResult`, at most once per purchase and launch, which never asks for a sign-in, and RevenueCat merges the two customers. An entitlement granted by hand in RevenueCat therefore unlocks nothing; give a free copy with an App Store offer code. Test Store builds have no Apple record, so they use RevenueCat's answer.
- **Ad revenue sits next to purchases.** AdMob tells the app what each ad view earned (`onPaidEvent`); `adRevenueReporterProvider` (`features/ads/application/`) passes it to `StoreRepository.recordAdRevenue`, and RevenueCat adds it to the same customer. Only revenue is sent, not impressions or clicks: those stay in AdMob. RevenueCat's SDK queues reports and sends them later when offline; one it can't accept is dropped. Builds without a store key (Android today) report nothing.
- **Nothing is saved on the phone.** `storeEntitlementsProvider` starts empty and fills when the store answers, right after launch, without needing RevenueCat. Until then a paid cosmetic shows its default, and the stored loadout is untouched, so it comes back. A failed read keeps the last answer. Ownership is read again when RevenueCat reports a change and when the app returns from the background, one read at a time. `LocalEntitlements` ignores the locally saved coin purchases for items sold for money.
- **What this can't stop.** Someone running a modified copy of the app can skip any check on their own phone. The server doesn't check paid mascots online yet.
- **Purchase edge cases.** If Apple took the payment but RevenueCat then failed, the app finds the purchase in Apple's record and reports success. If the store says a product is already purchased, the app restores and reports success when the entitlement is then active. Ask to Buy shows a waiting note above a Buy button that still works, because a decline is never reported; an arriving entitlement clears the note. Players stay anonymous to RevenueCat: the Firebase uid is never passed.
- **Ads.** `adsRemovedProvider` is `no_ads` in the entitlements. `bannerAdsReadyProvider` watches it, so a purchase removes the banner at once; the interstitial controller reads it lazily (rebuilding it would reset its counters). Ads start once per session, on a menu, after the player has finished a match (`ads.match_finished` in the phone's preferences remembers it): `main.dart` reports each screen change, and whether ads may start there (`adsMayStartOn`: menus only, not How to play or a puzzle), to `AdsStartedNotifier.onScreen`, which calls `InterstitialController.start`. That first waits for the store's first answer (`StoreEntitlementsNotifier.ready`), so a paying player is never mistaken for one who has not paid; if ownership can't be read, no ads start. The gateway checks again right before opening the consent form and before starting the ad SDK, so a match started while the form loads is never covered; the next menu tries again. When `no_ads` is owned it initializes nothing: no consent form, no tracking prompt, and the Ad privacy choices row hides.
- **Cosmetics.** `LocalEntitlements.storeEntitlements` owns `Purchase(entitlement)` items. A locked pack item says "Supporter Pack" and its item screen opens the pack offer in a sheet.
- **Never during play.** The store UI lives in the Locker, the item screen and Settings only.

## How the rules are enforced

| Check | Catches |
|---|---|
| `dart format` | Style differences |
| `flutter analyze` | Types, lints, unawaited futures, import order |
| `tool/check_architecture.dart` | Imports that cross a boundary |
| `tool/check_ui.dart` | Hard-coded text, sizes and spacing; several widgets in a file |
| `flutter test` | Behaviour, theme contrast, Dart half of rules parity |
| Functions lint and tests | Types, Firebase-free rules, TypeScript half of rules parity |
| Emulator tests (CI) | Permissions, retries, races, deadlines |

`tool/check.sh` runs all but the last. CI runs the same script on pull requests and on pushes to `dev`, `staging` and `main`.

## Decisions

| Date | Decision | Why | Revisit when |
|---|---|---|---|
| 2026-12-08 | First release is friends-only | Prove the shared match first | Playtest data supports ranked play |
| 2026-12-08 | Interstitial ads only, at breaks | Never interrupt a match | Superseded 2026-12-12 |
| 2026-12-12 | Add one bottom banner on menus and in matches, next to the break interstitials; iOS asks for tracking (ATT) | Owner: production needs the revenue. A banner never covers or pauses the board | Ad revenue or player feedback says otherwise |
| 2026-12-11 | Stay on Firebase, no custom VPS backend | Online rooms already work on it, with no servers to run | Measured cost or latency becomes a problem |
| 2026-12-11 | Own platform channel for launcher icons, no package | Little native code, and the system remembers the choice | A third platform is added |
| 2026-12-11 | Import boundaries checked in CI | Written rules alone drift as the project grows | Not planned |
| 2026-12-11 | Colour means the player, shape means the letter | When colour followed X and O, a teal mascot playing O read as X | Playtesters still mix up their side |
| 2026-12-12 | Teach in a real, coached game against the easy bot, not a scripted tutorial | A designer playtester did not follow the scripted steps or see why the bot could play anywhere. Chess apps teach inside a real game | Playtests say otherwise |
| 2026-12-13 | First launch asks "Know how to play?" instead of forcing the coached game | Playtesters who knew the game wanted to skip; those who did not wanted the rules first | First-session drop-off says otherwise |
| 2026-12-13 | Arabic is the second language; the board never mirrors | Owner: many players find English hard. Positions are named in tips and rules | A third language is requested |
| 2026-12-13 | Practice games stay out of Stats | They teach; the coach and Undo make them unlike a real match | Players ask to see them |
| 2026-12-14 | Daily puzzles are generated on the phone from the date, not served | Owner wanted a new puzzle every day with no upkeep; a deterministic, exactly checked generator needs no server, no network and no content work | Players want shared leaderboards or hand-picked puzzles |
| 2026-12-14 | Sound effects with `audioplayers` and Kenney CC0 files | One maintained plugin covers iOS and Android with low-latency players; CC0 needs no credit or licence fee | Music is added, or latency is audible on low-end phones |
| 2026-12-11 | Show your own online move before the server confirms it | Waiting for the round trip made every tap feel slow; the rules match on both sides, so refusals are rare | Refused moves become common |
| 2026-12-15 | Progression (XP, coins, achievements) is local, with an idempotent ledger and trust marks | Rewards need no backend and work offline; coins buy only cosmetics, so a forged balance harms no one else | Coins gain money value or can move between players: a server-side ledger first (see progression.md) |
| 2026-12-14 | Variant, time control, opponent and match type are separate; unknown variants are never read as Classic | A new mode must not mean editing every screen, and an old client must never silently play a different game | A variant needs rules that depend on the clock or the opponent |
| 2026-12-15 | Apps declare `supportedVariants`; the server refuses them rooms of any other variant | Installed apps cannot be updated from the server, and an old one would play Reset Rush under Classic rules without noticing | Forced app updates exist, or variants become data the app can load |
| 2026-12-23 | One Play tab instead of Home plus Arcade; Puzzles gets its own tab, Stats and Settings meet on Me | Players could not tell Home from Play, missed the daily puzzle and could not see past ones | Playtesters still get lost, or a ranked mode needs its own tab |
| 2026-12-23 | Only puzzles solved on their own day count toward the streak | Owner: once the calendar opens past days, a streak that can be filled in later means nothing | Players ask for a way to save a streak |

Add a row when a choice would be expensive to reverse.

## Known structural debt

1. Data-wiring providers for `game` and `stats` are in `presentation/`; move them to `application/`.
2. The Dart rules are pure but live in `game/data/`; move them to `game/domain/`.
3. Cosmetic definitions in `domain` carry Flutter colours and translated names.
4. `features/ads` has no layer folders.
5. `core/feedback/haptics.dart` reads settings from `app/`, and the shared `LogoWidget` reads the equipped cosmetics.
