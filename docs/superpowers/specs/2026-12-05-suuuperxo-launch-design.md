# SuuuperXO launch design

Status: Proposed for approval

## Product direction

**Playing together is the reason to recommend SuuuperXO.** Two friends should be able to go from an invite to a real Ultimate Tic-Tac-Toe match, understand their legal moves at a glance, and start a rematch together. The first release targets iOS and Android. Same-device play and solo play work offline and offer useful ways to learn the game.

For the first playtest, give four pairs the app and ask each pair to host, send an invite, finish a match, and rematch using separate phones. Observe where they need help. Aim for an installed-app invite to reach the lobby in under 30 seconds without instructions from the tester. Track time to first shared move and capture the points where invite, join, and rematch fail. Keep the basic playtest usable without production analytics accounts.

### Launch scope

- **Play Together** leads the home screen. Players can host, join by invite or code, or play on the same device. Hosting and joining online use a guest identity created on demand.
- **Play Solo** offers Easy, Medium, and Hard bots. An interactive tutorial, local save and resume, settings, and match history support both ways to play.
- **Custom rooms** hold two players. The host chooses untimed Classic or Speed before the match. Speed defaults to 15 seconds per turn with 30- and 60-second options. Both players see the rules before the host starts.
- **Store** sells a one-time Remove Ads unlock and cosmetic themes through the platform stores. Ads appear at eligible breaks after completed matches. All gameplay, room settings, and bot difficulties are free.

Public matchmaking, rankings, brackets, Wild power-ups, chat, friend lists, push notifications, subscriptions, paid currency, and cross-device profile sync are follow-up candidates. The first release concentrates on the experience of inviting and playing with somebody you know.

## Approaches

| Approach | What it costs and buys |
|---|---|
| **Flutter and Firebase — proposed** | Reuse the board, Dart rules, navigation, and state management. Firebase Auth, Firestore and Cloud Functions cover guest sessions, live state, and server commands through Flutter-supported integrations. The backend will need a small TypeScript rules implementation checked against the Dart rules. |
| Flutter and Convex | Convex gives reactive room queries and transactional mutations. Flutter community clients add a release-build validation step for auth refresh, lifecycle and reconnect. The backend also needs its own rules implementation. |
| Flutter and a VPS service | Choose the server language and protocol, including the option to run Dart on both sides. Own deployment, auth and realtime delivery, uptime, backups, and monitoring. Worth considering if shared Dart rules or hosting control becomes a priority. |

A React Native migration would require porting the current board and client rules. The release plan keeps Flutter and directs that work toward the shared match experience. Start locally with the Firebase Emulator Suite and prove a full two-device match using room codes. Add the link handoff, production commerce, and store submission after that path works. Cloud Functions deployment requires Firebase's pay-as-you-go Blaze plan. Confirm cloud billing before enabling it. [Firebase for Flutter](https://firebase.google.com/docs/flutter/setup) · [Firebase Cloud Functions](https://firebase.google.com/docs/functions) · [Firestore transactions](https://firebase.google.com/docs/firestore/manage-data/transactions) · [Convex Flutter client](https://pub.dev/packages/convex_flutter)

## Player flow

```text
Home → Play Together → Host Online / Join Online / Same Device
Host Online → Classic or Speed → Lobby → Share Invite → Start Match
Invite or room code → Join lobby as guest → Match → Result → Rematch
Home → Play Solo → Difficulty → Match
Home → How to Play → Interactive tutorial
```

- **First session.** Land on Home or the incoming invite. Offer a short, replayable tutorial that demonstrates the forced-board rule and what happens when the destination board has closed. During a new player's first match, use contextual turn guidance that can be dismissed. Offline play opens without any backend call.
- **Create and join.** The waiting lobby shows the rules, room code, share action, and both seats. The host starts once the guest is present. The guest taps Join after reviewing the mode. Generate readable random room codes, normalize pasted spaces and case, expire unused invitations after 24 hours, and close new joins when both seats are filled or the host leaves. Explain invalid, expired, and full rooms and provide a way to re-enter the code. Use preset guest names and avatars online for the first release.
- **Invite handoff.** Use HTTPS Universal Links on iOS and App Links on Android. Preserve the intended room when the installed app opens cold or resumes. If the app is missing, the web landing page shows store links and the room code to copy for after installation. Select the production domain before platform association and keep the code flow usable in every environment. [Flutter navigation cookbook](https://docs.flutter.dev/cookbook/navigation) · [Firebase Dynamic Links deprecation](https://firebase.google.com/support/dynamic-links-faq/)
- **Play and reconnect.** Show whose turn it is, which boards can be played, and the last confirmed move. While an online move is pending, show its pending state and prevent a second submission. If the app loses connection, retain the board with a reconnect status and pause local input until it resyncs. Reopen an active room with the same guest session after a background, process restart, or brief network loss. The original guest session owns its seat. A reinstall or switch to a different device may require a new invite and a new match.
- **Finish and rematch.** Show the winner or draw, and distinguish a timeout, resignation, or expired match from a board win. Either player can offer a rematch. Both must accept before the server creates a new match in the same room with the same rules, swapping first move and marks. Keep the completed result available until players leave or a rematch begins. Show when a player declines or leaves.

## Rules and state

Start with the tested Classic rules in `GameRepository`. Extract the rule transition from time, UI and storage effects as needed. Use the same board presentation for local, bot and online games. Local play applies moves in Dart. Online play renders confirmed server state and sends commands through a room client. Use shared JSON fixtures to compare Dart and TypeScript on legal and illegal moves, board closure, free choice, meta-board wins, draws, and terminal states. Validate indices before indexing the board.

Bot choices come from the same legal move set as the player. Easy samples legal moves with simple priorities. Medium wins or blocks immediate threats and considers which board it sends you to. Hard uses a time-bounded lookahead, and search runs off the UI isolate when profiling shows it could block frames. Measure strength through tactical fixtures and seeded head-to-head games. Cancel or discard pending bot moves on undo, restart, exit and session changes. An undo in solo play returns control to the human. Same-device play undoes one move. Online play uses resign and rematch.

### Online authority

The backend owns rooms, seats, game versions, deadlines, terminal results, and rematch votes. A Firestore listener provides the latest authorized snapshot. A submitted move carries a match ID, expected version, unique command ID, and board and cell coordinates. A Cloud Function authenticates the seat, checks the version, turn, deadline and legality, and commits the next state and move receipt in a Firestore transaction. Repeating a committed command returns its original outcome. Stale commands refresh the client from the authoritative snapshot. Keep invite lookup separate from member-only reads. Deny direct client mutations to match state, constrain who can read it, and rate-limit room creation and join attempts.

In Speed, the server records a deadline at each turn change. Missing it forfeits the match, including when a player backgrounds the app. A scheduled timeout validates the expected version and deadline in the same transaction before finalizing the result. Keep the deadline in durable state so a missed schedule can be retried and an abandoned client cannot strand the match. The move handler enforces the deadline independently so a slow timeout worker cannot admit a late move. The client countdown follows the server deadline and resyncs after reconnect. Classic allows a player to return after disconnect. An unfinished Classic match expires without a winner after 24 hours of inactivity. An explicit resignation is a loss. Keep those outcomes distinct in match history.

Store offline matches and settings on the device and key completed history by match ID so retries cannot count a result twice. Keep online history tied to the guest identity and use committed results for stats. Retain compact result summaries for the owner's history and remove live room state, invite records, and command receipts within seven days of room closure. Provide guest data deletion in Settings and a public deletion request path. On deletion, remove the identity and its history, close active rooms, and anonymize the deleted player's details in the other player's result history. Purchases remain tied to the store account for restore. [Apple account deletion guidance](https://developer.apple.com/go/?id=ar-ad-support) · [Google Play account deletion guidance](https://support.google.com/googleplay/android-developer/answer/13327111)

## Board, motion, and device behavior

Carry forward the existing dark board and use contrasting X and O marks. Establish the board and the turn indicator as the main visual hierarchy. A confirmed move lands with a short mark animation and calls attention to the destination board. A small-board win is indicated in place. Hold the winning line briefly before the match result. Match animations must handle fast consecutive updates and resolve directly to the latest state when the user resumes after missing several moves. Reduce motion to static highlights and concise fades when the OS preference is enabled. Respect independent sound and haptic settings.

Use a square board sized from available constraints, safe areas, and space for the turn and result controls. On a narrow phone, offer a focused board with larger cells, a route back to the overview, and enough context to choose among legal boards. On wider layouts place match controls beside the board when it improves board size and reading order. A player should always be able to answer “whose turn is it, where can I play, and what just changed?” Use contrast plus borders, shapes, and labels. Give screen readers board position, cell position, ownership and legal-move state, and announce turn and result changes without reading every board on every move.

Verify compact and standard phones, tablets in portrait and landscape, large text, reduced motion, VoiceOver and TalkBack. Include safe-area insets, long names, offline entry, loading, empty history, and failed network requests. Profile normal matches and Hard bot turns on a representative lower-end Android device using a release-like build. Prefer motion that preserves immediate input feedback and gives players time to read the board.

## Commerce and release

- Sell Remove Ads and a small theme catalog as non-consumables at prices returned by StoreKit and Google Play Billing. Grant entitlements only after store verification through the selected purchase integration. Process purchase completions idempotently, provide Restore Purchases, and reconcile refunds or revocations when online. Honor previously verified entitlements offline and suppress ads while entitlement status is still resolving. Test cancellation, pending purchases, interrupted completion, restore after reinstall, and duplicate notifications. [Apple In-App Purchase](https://developer.apple.com/design/human-interface-guidelines/apple-in-app-purchase) · [Google Play Payments policy](https://support.google.com/googleplay/android-developer/answer/10281818)
- Use Google Mobile Ads with applicable consent flows and test ads in development. A proposed starting cap is one interstitial after every three eligible completed matches and at least ten minutes between ads. Show ads at a deliberate exit from results to Home, outside of a ready rematch, with no ads in the tutorial, first completed match, lobby or active game. Missing inventory, network failure, and consent denial must leave navigation and rematch usable. [AdMob interstitials](https://developers.google.com/admob/flutter/interstitial) · [AdMob consent](https://developers.google.com/admob/flutter/privacy)
- The design assumes a general audience and no child-directed marketing. Confirm the target age groups, launch regions, and applicable privacy and ads settings before production ads are enabled. Confirm app identifiers, signing, production Firebase project, invite domain, store product IDs, and ad accounts before submission. Include app icons, screenshots, support and privacy pages, account deletion, review instructions for playing with a second phone, crash reporting, and a way to disable ads independently of gameplay. Use minimal telemetry for join and rematch failures and avoid collecting invite codes or player data in logs.

## Delivery and verification

1. **Prove the shared match.** In a development environment, play from room creation through join, result and rematch on two devices. Use backend tests for seat permissions, duplicate commands, simultaneous submissions, expired codes, and reconnect after a committed move whose response was lost.
2. **Complete both play paths.** Verify installed and uninstalled invite flows, Classic and Speed outcomes, rematch and resignation, same-device play without connectivity, and full matches with every bot difficulty. Restart the app in several match states and check recovery, turn ownership, and result history.
3. **Polish and release.** Run the device and accessibility matrix, run store sandbox purchases and test ads, exercise crashed or disconnected sessions, and observe real pairs using beta builds. Before submission, verify both platform release builds, production-like invite routing, and that no placeholder mode, purchase, or stats screen remains exposed.

The implementation plan can choose the test tooling, exact layouts, catalog artwork, and code structure. The invite domain, project and store identifiers, localized prices, and production deployment are release inputs. Each can be supplied when its work needs it.
