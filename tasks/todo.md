# Website: the game is out (2026-12-24)

Owner approved the text and link fix, then the publish (2026-12-24). Checked in headless Chrome: home, prod, staging, Android and broken invite links.

- [x] Invite page: App Store button first, for friends without the game. Android visitors see only "still in testing"; dev and staging invites say it is a test version, because the App Store build cannot open their rooms.
- [x] The steps for pasting a code fit both 1.0.0 ("With a friend") and 1.1.0 ("Friend online").
- [x] Home page: App Store button in the hero and at the bottom, "Get the game" in the header.
- [ ] After the deploy: check the live home page and the prod, staging and broken invite links.
- [ ] When Android goes public: add the Play link (`website/README.md`).

# Release 1.1.0 (12) (2026-12-24)

Owner: push 1.1.0 to Apple, and to Android for the testers; all five go-aheads given 2026-12-24. This section is the latest release status; the 2026-12-12 one below is history.

- [x] **Functions deployed to `suuuperxo-dev`, then `suuuperxo`** (2026-12-24, code at `24d4a2a`, all 14 updated on each). Both had been running code from 2026-12-11, before variants and the closed-room fix. Live two-player check on each project: Reset Rush created, joined and played; an app without variants is refused with `unsupported_variant`; Classic still works for it; a 15 s turn times out 3 to 4 s after its deadline. On dev, the log shows Cloud Tasks ended those turns, not the one-minute sweep. Test accounts deleted.
- [ ] **Emulator test that cannot pass reliably:** "a queued Speed turn finalizes at its stored deadline" (18 of 19 pass). Not load: the Cloud Tasks emulator in firebase-tools 15.38.1 ignores `scheduleTime` (`lib/emulator/taskQueue.js` only copies it to a header), so the task arrives before the deadline, `finalizeDeadline` rightly does nothing, and the task is used up. It passed only when a slow start delayed delivery. Rewrite it so it does not depend on the emulator's timing.
- [x] **Privacy page live** (PRs #29 and #30): RevenueCat, purchases, on-device progress, effective December 24, 2026. The site's other pages and app link files still answer 200.
- [x] Paid Apps agreement, bank account and both tax forms are Active (Codex, App Store Connect, 2026-12-24).
- [x] Store image 5 of 6 replaced on the 1.1.0 draft, iPhone and iPad, with the new Locker. The Play listing still shows the old one.
- [x] Android release APK tested on a Pixel 8 Pro emulator (API 36), installed over an older copy: four tabs, Settings, a bot match and system back, today's puzzle, a Reset Rush room on production, and the pack-only Crown without a buy button. No crashes. Not checked: a real Android phone, a second Android player, an ad on screen (none loaded).
- [x] App Privacy: Purchases added and published (App Functionality and Analytics, linked, not tracking), seen after a reload. The nine existing types are unchanged.
  - [ ] Later: Apple's preview lists Device ID, Coarse Location, Product Interaction, Crash Data and Other Diagnostic Data under both linked and not linked. It did before this change too.
- [x] Play: 1.1.0 (12) released to Alpha at 100%, no warnings, status "Changes in review" (Codex, 2026-12-24). The dashboard shows 12 opted-in testers, the number production access needs for 14 days in a row.
- [x] Apple: 1.1.0 (12), Remove Ads and Supporter Pack submitted together 2026-12-24 12:10 UTC, all Waiting for Review (submission `ca2e6384-445a-42b5-b88a-42938e4f9161`).
- [ ] After Apple approves: release 1.1.0 by hand in App Store Connect, then check a real purchase and Restore on the store build.

# Current release handoff (2026-12-12)

Replaced by the section above. The detailed sections below retain the evidence and earlier checkpoints.

- **Stores:** Play's closed track (Alpha) has 1.0.0 (3) live; 1.0.0 (5) plus the Ads, Data safety, Advertising ID and "Work" tester-list changes are in review (sent 2026-12-12, owner-approved). TestFlight: build 5 is in group **Friends**, status Testing. Apple App Privacy is published with AdMob's data types and tracking (Device ID, Product Interaction, Advertising Data). Nothing has been submitted for production or App Store review.
- **Play gate:** the lists hold 7 distinct email addresses; Play needs 12 testers opted in for 14 consecutive days.
- **Firebase:** all 14 Functions, including room cleanup and `deleteMyData`, are deployed to `suuuperxo-dev` and `suuuperxo` and smoke-tested live on both.
- **Website:** redeployed from `main` on 2026-12-12 (in-app deletion pages, Play signing keys in `assetlinks.json`), checked live.
- **Ads:** prod release builds request real AdMob ads from build 4 (interstitials) and build 5 (plus a bottom banner and iOS ATT). AdMob consent messages (EU, US) and the iOS IDFA explainer are published. Real ads get no fill until AdMob approves the account and apps.
- **Next:** wait for Play's review and AdMob approval; associate the AdMob apps with public store listings when available. Real ads stay empty until AdMob approves (the owner's TestFlight install shows no banner for that reason). A staging build (Google test ads) is installed on the owner's iPhone to see the ad layout.

# Four tabs: Play, Puzzles, Locker, Me (2026-12-23)

Owner approved the FigCraft design and one rule: only puzzles solved on their own day count toward the streak. The owner has more UI changes to list before 1.1.0 is published.

- [x] Home and Play are one tab. It shows today's puzzle, the picked mode and three ways to play (bot, friend online, two players on one phone). The mode list opens from the mode card.
- [x] Puzzles tab: today's puzzle, the streak and a calendar back to the first puzzle (2026-12-14). A dot on the tab until today's puzzle is finished.
- [x] Me tab: level, achievements and results, with Settings behind the gear.
- [x] One header (`TabHeader`) on every tab, so the coins do not move. Tabs scroll behind the navbar. The picked mode has a check mark; the others have no coloured outline.
- [x] Design file: approved frames moved to Current screens, old Home, Arcade and Stats to Archive. Compared with the backup from before the sync: only the frames meant to change differ. The smaller Play layout for the ad banner is not drawn.
- Review (Codex, 2026-12-23, working tree on `ac94ec9`): two clock findings.
  - Fixed, test failed first: a puzzle finished before its day, after moving the phone's clock back, counted toward the streak.
  - Kept on purpose: if the clock or time zone jumps while the app stays open, "today" is stale until the app is reopened or its midnight timer fires.
- Checks: 745 Flutter tests (132 skipped), 36 Functions tests, formatting, architecture, UI and analyzer all pass.
- [x] Simulator (dev, iPhone, iOS 26.4, with the test banner): coins in the same place on all four tabs; Settings and back; Reset Rush with 15 s picked, shown on Play and used by the match; December 22 solved late turned green with no streak; today's puzzle gave a 1-day streak and cleared the dot; both survived a relaunch; Arabic with the real font.
  - Found there and fixed, test failed first: with the ad banner, the tiles touched the navbar and "How to play" was hidden. The mascots and logo now shrink when height is short.
- Debt: `_roomyHeight` in `home_screen.dart` is a measured number (623). Adding a row to Play means measuring it again; `tabs_screens_test.dart` fails if it no longer fits.
- Not checked: a real phone, Android, VoiceOver. Tests only: Play without an ad (a new player's first screen; exact fit at 390×844), friend online, hinted days in the calendar, and midnight passing while the app is open. On an iPhone SE, Play still scrolls to "How to play".

# Locker redesign and navigation lag (2026-12-23)

Owner approved the "Locker you can try on" frames and reported a bit of lag when moving between screens.

**Lag**: measured on the owner's iPhone (60 Hz) in a release build that sends real taps and records every frame, 15 moves, 2 rounds, three setups: normal, without vibration, without ads.
- [x] Before: no dropped frames in 90 moves; the first new frame is on screen 6 to 30 ms after the finger lifts. Vibration makes no difference. The one fault: with an ad showing, starting a match moved the page being left by 62 pt during the slide (0 pt without an ad).
- [x] Cause: `AdBannerFrame` resized the whole navigator, so both pages took the new page's layout. Fix: the banner lies over the pages, each page keeps its own room (`BannerSpace`), and the ad hides during the slide.
- [x] After: the page being left moves 0 pt with an ad showing (2 of 2 match starts; 62 pt in 4 of 4 before), still no dropped frames, and the slowest frame when a match starts takes 7 ms to build instead of 12. Only the first round counts (48 moves): the app went to the background during the second.
- Not changed: the page slide itself is iOS's standard 500 ms. Android was not measured.

**Locker**
- [x] The preview at the top wears what you tap: an owned item is equipped at once, a locked one is tried on with one action (buy, see the pack, or how to unlock). After buying, the action becomes Equip.
- [x] Leaving the tab, or picking another category, goes back to what you wear. Coming back from an item's own page keeps the try-on.
- [x] Four categories in one row, three items per row, "Yours" then "Still to get" (earned by playing, then coins by price, then the pack). Every locked item shows its price, level or progress.
- [x] The preview stays in place when there is room for it and the grid; on a small phone or with large text it scrolls with the grid.
- [x] Buying and equipping live in one place for the preview and the item page (`lockerAction`).
- [x] Design file: approved frames in Current screens, old Locker frames in Archive, the four Store frames redrawn with the new top.
- Review (Codex, 2026-12-23, working tree on `ac94ec9`): no blocker. Three findings, all closed: the preview ignored Reduce Motion when scrolling back (test failed first); a tall sheet opened from an item page could go under the top ad (reproduced: its top was at 0; now stops below); the test for moving the banner never loaded an ad (it does now).
- Simulator (dev, iPhone, iOS 26.4, test banner): categories, Lava and Candy Pop tried on, effects, and a recording of a match starting: the page being left does not move, and the ad comes back once the match is in place.
- Checks: 764 Flutter tests (132 skipped) and all static checks pass. Functions were not touched.
- Known, cosmetic: swiping back from practice, an online room or a finished match shows the ad over the bottom of the page underneath until the finger lifts.
- Last check before the commit (simulator, dev): equipping, leaving the tab and opening an item page during a try-on, the Supporter Pack popup and the delete-data sheet below the ad, and the Locker in Arabic. Found and fixed there: with the real Arabic font the preview's button was cut off by 1 pt (tests use a shorter placeholder font); a card alone in its row was as wide as the row for screen readers (test failed first).
- Not checked: Android, VoiceOver itself. Tests only: buying with coins.

# Owner's notes on the new tabs (2026-12-23)

- [x] The ad banner shows at the top of How to play and puzzles and below the practice match, so the back button no longer moves. The consent form still never opens there (`adsMayStartOn`).
- [x] Locker item page: the coins stay where the tabs have them, and the button reads "Buy for", a coin and the price. Screen readers still say "Buy for 900 coins".
- [x] Settings, Achievements and Play together run behind the home indicator instead of being cut off above it.
- [x] Pressing a card moves only the card. Cards without a fixed height used to grow by 4 pt.
- [x] Popups dim the page to 85% ink (sheets 54% before, match menu 70%). The Supporter Pack popup has its own background; "Restore purchases" used to sit on the page's button.
- [x] Locker redesign: approved and built, see the section above.
- Review (Codex, 2026-12-23, working tree on `ac94ec9`): no blocker. One suspected layout issue, reproduced and fixed, test failed first: very large text on a small phone pushed the item page off the screen. The header's text now grows to 1.3x at most. The Supporter Pack background came after this review.
- Simulator (dev, iPhone, iOS 26.4, test banner): every fix above, plus the Buy button in Arabic. The yellow "you have enough coins" button was seen only with a temporary edit, since reverted.
- Known: the banner is outside the page, so popups do not dim it. On a 320 pt phone, Reset beside "Tap a cell to try it" overflows sideways in a widget test (test font) from 2x text in Arabic and 3.1x in English; that row was not touched in this round.
- Checks: 752 Flutter tests (132 skipped) and all static checks pass. Functions were not touched.
- Not checked: Android, VoiceOver.

# Plan: 1.1.0 purchase and ad fixes, then accounts (2026-12-21)

From the owner's review of build 9. The owner rejected keeping an editable "what you own" list on the phone.

**1.1.0, before release** (first item built, needs a device check)
- [ ] Ownership comes from Apple's signed transactions (`Transaction.currentEntitlements`, checked on the phone). Code written 2026-12-21; tick after the TestFlight check below.
  - Nothing saved on the phone grants anything: not the old `store.entitlements_v1`, not RevenueCat's cache (its "verified" flag is stored in editable `UserDefaults` too), not the saved coin purchases (these could unlock pack items before).
  - Decided: entitlements granted by hand in RevenueCat unlock nothing. Give free copies with App Store offer codes (iOS 16.3+); the app has no redeem button yet.
  - Also fixed: a payment Apple took is no longer reported as failed when RevenueCat is down. Ads wait until ownership is known.
  - Review (Codex, 2026-12-21, against `fe2761a` plus the working tree): fixed the failed-read ad gate, overlapping reads and the RevenueCat-only refresh. Kept on purpose: a purchase that just succeeded counts for that session even if Apple's list lags.
  - Verified on a simulator (dev, RevenueCat Test Store, 2026-12-21): buying the Supporter Pack unlocked Crown and removed the banner at once; after a relaunch, no consent form, no banner and no ownership list in the app's preferences. Faked saved lists (old ownership list, coin purchases, grandfathered items) on a fresh install left Crown locked and the banner up, and a failed purchase unlocked nothing.
  - Verified by tests, for the App Store path: Dart side only (705 Flutter tests, 131 skipped; 36 Functions tests; all static checks). The Swift code compiles, but its StoreKit tests (`ios/RunnerTests`) never passed: the simulator refuses StoreKit test sessions (`notEntitled`), so they skip there.
  - [ ] Run `ios/RunnerTests` on a real iPhone: buy, refund, Ask to Buy.
  - [x] Prod TestFlight build 1.1.0 (10) from `e073786`, uploaded 2026-12-21 with the API key and the manual "suuuperXO App Store" profile, for the Internal group only.
  - [x] TestFlight build 10 on the owner's iPhone: update, relaunch in airplane mode, reinstall. All worked, and purchases came back after the reinstall without tapping Restore (owner's report, 2026-12-21).
- [x] Automatic restore on iOS: the app reads Apple's record at launch (confirmed on the owner's iPhone, build 10). After a reinstall it also reports the purchase to RevenueCat (`syncPurchasesForResult`, never `restorePurchases`), so the new Support ID finds it (2026-12-21). RevenueCat merges the two anonymous customers.
  - [x] Prod TestFlight build 1.1.0 (11) from `484f176`, uploaded 2026-12-21, in group Internal: Support ID, version 1.1.0, ad revenue reporting.
  - [x] TestFlight build 11 on the owner's iPhone (2026-12-22): after a reinstall the new Support ID was merged into the original customer holding the Supporter Pack (checked with RevenueCat's API). The dashboard lists the customer under its original ID, so searching the new one finds nothing.
  - [x] Prod TestFlight build 1.1.0 (12) from `102b299`, uploaded 2026-12-23, in group Internal: the four tabs, the new Locker and the steadier page changes.
  - [ ] Build 12 on the owner's iPhone: update from 11, purchases still there, page changes with a real ad.
  - [x] The Support ID row shows no id, only copies it (owner's request, 2026-12-22). Simulator: the clipboard held the whole id.
  - [ ] Android has no such read, so it needs its own automatic restore before its store opens. RevenueCat must stay on "Transfer to new App User ID".
- [x] Ads start only after ownership is known and the first match is finished, back on a menu: consent form, tracking prompt and first ad request (2026-12-21). Later launches start them on Home.
  - A saved flag (`ads.match_finished`) decides, because match history leaves out two-player games on one phone. People who already play finish one more match after updating before ads return.
  - Verified: 710 Flutter tests (131 skipped), 36 Functions tests and all static checks. On a simulator (dev): new player saw nothing on Home or in Settings, the prompt opened on Home after a finished two-player match, "Don't allow" was followed by the test banner, and a relaunch showed no prompt again.
  - Tests only: a match started while the form loads is not interrupted (the form loads too fast to beat by hand). Not checked: Android, a prod release build, the European consent form.
  - Review (Codex, 2026-12-21, working tree on `e073786`): fixed SDK start during a match and the banner waiting for the first interstitial. Not changed: an online match may not count if the player leaves within the milliseconds its history takes to save, or if saving fails; their next match counts.
  - Found, already there in build 10's code path: after the consent form closes, it stays in the accessibility tree for that session (invisible, taps pass through). It comes from Google's form. Check with VoiceOver on a phone.
- [x] Support ID (the RevenueCat app user ID) in Settings → Purchases, copyable (2026-12-21). Checked on a simulator (dev) in English and Arabic; the clipboard held the whole id.
  - Review (Codex, 2026-12-21, working tree on `7f82fdc`): one finding, fixed with a test: something bought elsewhere later in a session was not reported until relaunch.
- [x] Settings showed version 1.0.0 in the 1.1.0 build (2026-12-21). `localization_test.dart` now fails when the text differs from `pubspec.yaml`.
- [ ] Ad revenue in RevenueCat: built 2026-12-21 from our own code (the ready-made `purchases_admob_flutter` needs `google_mobile_ads` 8.x; we use 9.x). Only revenue is sent, not impressions or clicks.
  - Verified: 724 Flutter tests, 36 Functions tests, all static checks. On a simulator (dev) the test banner's paid event reached RevenueCat's queue with the right placement, unit and ad view ID, was sent when the app came back from the background, and a refreshed banner got a new ID. Test ads earn 0. Tests only: the ad between matches. Not checked: the RevenueCat dashboard, real money.
  - Review (Codex, 2026-12-21, working tree on `556a8f4`): no blocker. Fixed: the callback no longer holds a provider ref, a refresh test, one wrong sentence in the docs.
  - [x] AdMob "Impression-level ad revenue" turned on (Codex, 2026-12-21, account zg0ul.contact, pub-5540822569369217), still on after a reload.
  - [ ] Owner: App Privacy answers in App Store Connect may need "Advertising Data" for analytics too. The updated privacy page must be deployed before release.

**Next version: optional accounts**
- [ ] Sign in with Apple or Google, linked to the guest ID so it stays the same. Guests lose nothing; offline play still never needs the backend.
- [ ] Progress sync: phone first, then the server. Merge by reward event, so two phones never lose or double coins. The server keeps the ledger; local coins are editable today.
- [ ] The server learns purchases from RevenueCat and refuses paid mascots online that the player doesn't own. Today it checks only the shape of the mascot id (`functions/src/rooms.ts`).
- [ ] Full account deletion in the app; update the privacy page, `docs/architecture.md` and store privacy answers.

# Audit fixes (2026-12-18, uncommitted on `feat/store`)

From a whole-repo audit; the owner approved fixing all of it, including adding `firebase_app_check`.

- [x] `previewRoom` refuses an invite whose room is closed or gone (`expired_invite`). Emulator test failed first, then passed.
- [x] Removed the unreachable write-then-throw branch in `joinRoom`.
- [x] One `finishMatch` in `matches.ts` replaces four copies; receipt, command-id and room-id helpers live once in `rooms.ts`.
- [x] `createRoom` validates `turnSeconds` before counting a rate-limit attempt.
- [x] Removed unused packages (dio, fpdart, flutter_secure_storage, flutter_screenutil, hugeicons, cupertino_icons) and `MetaBgWidget`.
- [x] App Check on the client: DeviceCheck (iOS), Play Integrity (Android), debug providers in debug builds. Activated only on the online path.
- [x] App Check console (Codex, computer use, 2026-12-18): Apple key `V8GGB5Q6PM` (team `9T5A8JHLQQ`, DeviceCheck only; .p8 in the owner's Downloads). DeviceCheck registered for the iOS apps in `suuuperxo` (prod) and `suuuperxo-dev` (dev, staging, legacy). Nothing enforced.
- [x] Play Integrity API linked to Cloud project `suuuperxo` (211187181566) in the prod Play Console app (2026-12-20). The Play account `zg0ul.contact@gmail.com` had to be made Owner of the Cloud project first; Firebase/Cloud use `zg0ul.mo@gmail.com`.
- [x] Prod Firebase Android app (`1:211187181566:android:f49005ab97deef5ce7c2af`) has SHA-256 `FB:53…98:E7` (classical app signing) and `C4:00…AB:60`, added with `firebase apps:android:sha:create` and listed back (2026-12-20). Not the post-quantum `F0:FC…`.
- [x] App Check in `suuuperxo` shows Play Integrity (Android) and DeviceCheck + App Attest (iOS) as Registered (owner's screenshot, 2026-12-20). The client sends DeviceCheck only; App Attest registered is unused. Staging is skipped until it ships through Play.
- [x] App Check key `AuthKey_V8GGB5Q6PM.p8` moved from Downloads to `~/Documents/keys/apple/` (owner-only permissions, 2026-12-20). The In-App Purchase key `AADM2AMZAJ` has no local copy; RevenueCat holds it.
- [ ] Owner: also store `AuthKey_V8GGB5Q6PM.p8` in the password manager.
- [x] `firebase_app_check` is pinned to 0.5.2: 0.5.3 needs Firebase iOS SDK 13.3, but `firebase_crashlytics` 6.1.0 pins 13.2.0, and the iOS build failed to resolve packages. Upgrade FlutterFire packages together.
- [ ] Turn on enforcement (`enforceAppCheck: true` in `setGlobalOptions`, `functions/src/options.ts`) only after the console shows nearly all requests verified and builds without App Check are gone. Enforcing earlier refuses every older install online.
- [x] Verified 2026-12-18: `tool/check.sh` passed (691 Flutter tests, 131 skipped; Functions lint + 36 unit tests). Emulator suite 18/19; the one failure, "a queued Speed turn finalizes at its stored deadline", also fails twice on unchanged HEAD on this Mac, so it predates these changes. Cross-family critic review: nothing blocking.
- [x] Builds (2026-12-18, merged with `dev`): Android dev debug APK and iOS dev debug simulator app built.
- [ ] Not verified: App Check on a real device. The queued Speed-turn emulator test fails on this Mac on unchanged code too and passes in CI: its task runs only after the test's 8 s window. Not the emulator ignoring `scheduleTime` alone, and not the metadata lookup timeout (both tried).

# In-app purchases: Remove Ads + Supporter Pack (2026-12-15, `feat/store` off `feat/arcade`, local only)

The owner approved this contract on 2026-12-15. App Store product IDs can never be reused, so don't rename them.

| Product (non-consumable) | Product ID (App Store, RevenueCat) | Price | Entitlements |
|---|---|---|---|
| Remove Ads | `com.zg0ul.suuuperxo.remove_ads` | $2.99 | `no_ads` |
| Supporter Pack | `com.zg0ul.suuuperxo.supporter_pack` | $5.99 | `no_ads`, `supporter_pack` |

- **Pack exclusives** (new, legendary, `Purchase(StoreIds.supporterPack)`): Crown mascot, Aurora and Synthwave boards, Gilded symbols, Sparkle placement, Fireworks victory.
- **New earnable items:**
  - Zig mascot (level 5)
  - Puff mascot (coins, rare)
  - Sunset board (level 4)
  - Ocean Deep board (coins, rare)
  - Candy Pop light board (30 matches)
  - Lava board (coins, epic)
  - Brush symbols (level 7)
  - Splash placement (coins, common)
- **Rules:**
  - RevenueCat (`purchases_flutter`) runs in `features/store/data/` only.
  - dev and debug builds use RevenueCat's Test Store. Prod uses iOS only for now; Android hides the store until Play is set up.
  - Never sell coins. Never put an existing free or earned item behind a payment. Prices come from the store.
  - Restore lives in the Locker and in Settings.
  - Entitlements are cached on the phone. Launch never waits for RevenueCat.
- **Owner-only steps:**
  - The Paid Apps agreement, tax and banking in App Store Connect.
  - The In-App Purchase key (.p8) for RevenueCat.
  - The review screenshot for each product.
  - The App Privacy update (Purchases → Purchase history).
- [~] Dashboards (Codex child, 2026-12-15)
  - Done in App Store Connect: both products are in Prepare for Submission, with English and Arabic text verified. Supporter Pack is IAP 6847749691; Remove Ads is 6847718522.
  - Done in RevenueCat Test Store: both products, both entitlements and the Current `default` offering with packages `remove_ads` and `supporter_pack`.
    - That offering also has a template "Lifetime" package. Codex was not allowed to delete it, so the app must pick packages by id and never list every package.
  - Test Store public key: `test_RgFQhMtXhvobaMLPnvJrHpTbrxF`.
  - In-App Purchase key created (Key ID `AADM2AMZAJ`); the .p8 is in the owner's Downloads.
  - Done (2026-12-16): the owner attached the .p8 and saved the App Store app "suuuperXO iOS". Codex then added both products, attached them to `no_ads` (both) and `supporter_pack` (pack only), and put them in the `default` packages. Checked after a reload.
  - App Store public key: `appl_DtDwqtYcwaEpvykmoYaiJPtldqC`. The optional App Store Connect API key in RevenueCat (for import and price checks) is not set.
- [x] Prod `appl_` key filled in, and "prod iOS has a RevenueCat key" unskipped, so CI fails if it is ever emptied (invariant 5).
- [x] Store code (executor A, `6b188db`), merged into `feat/store`. A cross-family review then found 8 defects. 7 went to a fix pass; the 8th is the prod-key blocker above.
- [x] New cosmetics (executor B, `a66117b`), merged into `feat/store`
- [x] Merged; cross-family critic review; fixes in d8dd497. Debug-only Test Store fix in 2c27c3e: a staging profile build crashed on launch on the owner's iPhone.
- [x] `tool/check.sh` at 2c27c3e (2026-12-16): all checks passed, 689 Flutter tests (132 skipped), Functions lint + 36 unit tests.
- [x] Staging debug build on the owner's iPhone launches with the Test Store, no crash. The wireless VM Service connection was refused (403), so it exited.
- [x] Prod TestFlight build with payments: 1.1.0 (9) from ed7e8d8, uploaded 2026-12-16 23:42 with the API key and the manual "suuuperXO App Store" profile.
  - 1.0.0 was refused because Apple had approved it.
  - Processed VALID and added to the prod app's Internal group (IN_BETA_TESTING). Not added to the external Friends group.
- [x] Sandbox purchase and Restore after a reinstall work on the owner's iPhone (owner's report, 2026-12-21). XP, coins and achievements were lost with the reinstall: they are stored only on the phone.
- [ ] Owner: set up Apple Server Notifications in RevenueCat, so refunds of one-time purchases are detected. No record that this was done.
- [x] TestFlight internal build (owner asked 2026-12-16, to see the new content away from the Mac): staging 1.0.0 (8) from 50227df, build number set by flag (pubspec stays +7).
  - Uploaded 2026-12-16 with App Store Connect API key JM4CM84594 (App Manager), after Xcode's Apple ID sign-in expired again.
  - The key can't use cloud-managed certificates, so it was exported with manual signing: local Apple Distribution certificate plus the new API-made profile "suuuperXO Staging App Store". The old Xcode-made staging store profile was moved aside to the session scratchpad.
  - Processed VALID, then added to the staging app's Internal group (the owner is its tester), via `POST /v1/builds/{id}/relationships/betaGroups`. The group-side endpoint answered 404.
  - The store is hidden in this build (staging release). Online Reset Rush needs the Functions on `suuuperxo-dev`.
  - Not verified: the build launching on a device.

# Arcade, progression and retention update (2026-12-14, `feat/arcade`, local only)

Owner brief: Reset Rush + an extensible rules system, Arcade mode selector, XP/levels/coins/achievements, cosmetics, post-match rewards, analytics, retention and AI Arena plans. Owner chose: commit each pending branch locally and combine them into `feat/arcade`; no push, merge to dev, deploy or store build without asking.

- [x] Phase 0: committed `feat/analytics` (21a1525), `feat/sound` (5f13c13), `feat/puzzles` (a458f48), `feat/result-details` (13240b8); merged into `feat/arcade`. Reviewed each; fixes: puzzles 97643bb (hint persisted, UTC day count, SplitMix64 generator v2, "tomorrow" copy), sound 973a011 (Android player leak, Android audio usage, old jingle replay).
- [x] Phase 1 foundation: `GameVariant`/`TimeControl`/`OpponentKind`/`MatchType`; Reset Rush rules in Dart, TS and the bot `Position`; termination rule from simulation ([docs/variants.md](../docs/variants.md)); match history and online results carry variant + clock (legacy `mode` still written and read); analytics carries all four axes plus duration, resets, boards won/lost, abandon, rematch votes. Tests: 16 new shared fixtures (TS 36/36, Dart parity 30/30), 400 random Reset Rush games (legal, terminate, invariants), bot parity on random games of both variants, history compatibility. `tool/check.sh` (SKIP_FUNCTIONS=1) passed after one fixture fix.
- [x] Online Reset Rush (490c261, merged): `createRoom` takes `variant` (stored on room + invite, echoed back; unknown → `unknown_variant`); `previewRoom`/`joinRoom` take `supportedVariants` (absent = Classic only) and refuse other variants with `unsupported_variant` for a new seat only; start/rematch use `initialBoard(variant)`; outcome reasons `majority`/`most_boards`; result docs store `moveCount` from the board counter and `variant` when not Classic. App: mode chips on Play together (preselected from Home/Arcade), variant on lobby/invite/match header, update-the-app screens for unknown variants, `RoomError.unsupportedVariant`/`variantUnavailable`, and an old-server guard (a Reset Rush create that comes back without the echoed variant is left and reported). Emulator: new `variants.emulator.test.ts` and `rooms.emulator.test.ts` pass; known `deadlines` Speed failure unchanged; full emulator suite not rerun after the last server change. Not verified: two phones, Arabic on a device.
  - [ ] **Deploy Functions (supportedVariants gate) before shipping a build that offers Reset Rush rooms** (owner's go-ahead needed).
  - [x] Fixed `PlayerIndicator` overflow at 320 px / 1.3× text with long turn counts (pre-existing; Reset Rush reaches 100+ turns): a narrow header shrinks the mascot and X/O mark. Test failed first (24 px overflow at "Turn 120"), then passed.
  - [ ] Playtest a Reset Rush room on two phones (EN + AR), including an optimistic capture on a slow network.
  - [ ] Owner: old apps refused a Reset Rush room show their generic error (they don't know the new code). Acceptable?
- [x] Reset Rush game feel (93fbbb9, merged 9ed4ba8): on a wiping capture the line draws, the big mark lands, a ring in the capturer's colour sweeps out (heavy haptic + `reset` sound at ~324 ms), wiped marks dissolve, cleared boards dip and settle (~900 ms). Overlay only: the board is already in its new state and takes taps; undo/restart/new match cancel it. Reduced motion keeps haptic, sound and the screen-reader announcement only. Free-move copy now says the boards were wiped (it wrongly said "finished"). Rules card on the first Reset Rush game + Rules in the match menu (local flag `intro.resetRushRules`). `VariantPreview` on the Arcade cards. Classic change: the big-mark scale-in starts at 0.6 instead of 0.8. `tool/check.sh` passed in its worktree (517 tests); frames looked at (`SCREENS=1 test/screens/reset_rush_screens_test.dart`). Not verified: on a phone.
  - [ ] Replace the placeholder `assets/sounds/reset.wav` (synthesized by `tool/make_reset_sound.dart`, not listened to) with a designed sound before release.
  - [ ] Playtest the wipe on iOS and Android: timing (`ResetTiming`), haptic after the click, sound; bot replying mid-effect; online captures by snapshot.
  - [ ] Owner: show the Reset Rush rules card in online rooms too? Should the preview follow the equipped board theme? Delay the free-move bubble after a wipe?
- [x] Progression (0553ea3, merged 6a6f5e6): `features/progression/` — economy constants (`economy.dart`), level curve `min(100+30(L−1), 600)`, 9 achievements over `MatchFacts` (capture order replayed for local games, tracked from server snapshots online, null when not seen from the start), pure idempotent engine (ledger: match ids for 30 days, max 2,000; `offline`/`verified_online`), <10 moves pays nothing, coins for the first 15 rewarded matches a day. Online pays only on the server-confirmed finish or the synced result doc. Puzzles pay on solve and now log `puzzle_start`/`puzzle_solved`. Cosmetics: `Coins(price)` by rarity, Level/Achievement unlocks, Locker buy button and coin balance; Doodle symbols → level 3, Neon Arcade → `rush_winner`, Obsidian Gold → 900 coins (players who had them equipped keep them). UI: level badge + coin pill on Home, reward summary on match/room/puzzle results (never blocks Play again; reduced motion shows final values), Achievements screen at `/achievements`, disabled rewarded-doubler flag. Docs: `docs/progression.md`, architecture, analytics, privacy page (on-device progress). `tool/check.sh` passed in its worktree (553 tests). Not verified: device, Arabic/RTL.
  - [ ] Playtest progression on devices in EN and AR: Home header fit, reward summary feel and haptic, Locker buy flow, online result rewards arriving.
  - [ ] Owner: confirm economy balance (≈400 coins early from first achievements, then ~10 per win, ≤150–240/day; Obsidian Gold ≈ a week) and the three re-gated Locker items.
  - [ ] Owner: bump the privacy page's effective date for the on-device progress clarification?
  - [ ] Before coins ever gain money value or move between players: a server-side reward ledger (`docs/progression.md`).
- [x] Arcade (35d959f): the Play tab lists each variant (personality, tagline, rules, animated preview, "New" on Reset Rush), a clock, then Play vs Bot / With a friend / Pass & play. Home chips (Classic, Reset Rush, Speed) share the pick (`playSelectionProvider`, in memory). Navigation tests: the Arcade starts the picked mode and clock; Home and the Arcade share it. Renders looked at: Home, Arcade.
- [x] Bot in Reset Rush (scratch arena, `work/`, not committed): Hard beat Medium 23–0–1 (Classic 21–0–3). Reset Rush playouts cost ~3× (149 vs 59 moves), so Easy–Hard still finish their iteration counts; Impossible, which is time-bound, searches ~⅓ as much. Impossible beat Hard 9–3 and Medium beat Easy 40–0 in Reset Rush, so the ladder holds.
- [x] Final `tool/check.sh` on `feat/arcade` at 6a6f5e6 (with Functions): all checks passed, 600 Flutter tests (95 skipped screenshot tests), Functions lint + 36 unit tests. Emulator suites ran in the online agent's worktree only (rooms + variants pass; known `deadlines` Speed failure).

# While the stores review: next work (2026-12-14)

Owner: keep improving while production review runs. Chosen: housekeeping, analytics, sound, Stats gaps, puzzles. Remove-ads purchase postponed. Multiplayer verified by the owner on phones; invite links open the installed app.

- [x] Housekeeping: `fecc7d6` (notes, regenerated `*.g.dart`), then PRs #25 (`feat/board-turn-and-theme` → dev), #26 (→ staging), #27 (→ main), all merged with CI green. Tag `v1.0.0+7` on `073f6ad` (the build 7 commit), pushed. New branches start from `fecc7d6` (= dev = main), one worktree each: `../suuuperxo-puzzles`, `../suuuperxo-sound`, `../suuuperxo-results`. Analytics stays in this tree.
- [x] Analytics (`feat/analytics`, uncommitted): `match_start`/`match_end` (mode, opponent, bot level, outcome, move count, end reason) from `GameController` (bot, same device, practice as mode `practice`) and `RoomController` (online, once per match, also after a resume); `ad_shown` when an interstitial shows; `practice_complete`, `room_created` (mode), `room_joined`, `invite_shared`. Event vocabulary is typed in `core/telemetry/app_analytics.dart`. Tests with `RecordingAnalytics`: bot win, same-device win, practice, timeout, no double end; online start once, end once, resume; ad shown; practice complete once; room created, joined, invite shared. `tool/check.sh` passed.
  - Correction: prod did not "already collect". No Firebase config file has a Google Analytics measurement ID, so events go nowhere until **the owner links Google Analytics** in the Firebase console for `suuuperxo-dev` and `suuuperxo` (Project settings → Integrations). Then check DebugView on a dev build. Not verified: any event arriving in Firebase.
- [x] Stats gap (`feat/result-details`, uncommitted): the server's `players/{uid}/results` doc now stores `turnSeconds` and `moveCount`; the app prefers them and still reads the room for older docs. Emulator test first failed (`undefined !== 15`), then passed; Functions lint and unit tests pass; `firebase_results_source_test.dart` covers both doc shapes; `tool/check.sh` passed. `deadlines.emulator.test` "a queued Speed turn finalizes at its stored deadline" fails locally before and after the change (unrelated; CI ran it green on recent PRs). **Needs a Functions deploy to dev and prod (ask first).** Until then new results look like before.
- [x] Sound (`feat/sound`, uncommitted): `audioplayers` 6.8.1 (adds only it and `synchronized`). Effects: place (any mark), capture (a small board won by anyone), Speed tick for the last 5 s, and one jingle on the result: win, lose, draw. Dropped from the plan as noise: separate opponent place, board lost, button taps. Settings → Sound effects. Mixes with the player's music, respects the silent switch, stops trying if the plugin fails. Tests: setting gate, each asset exists, Speed tick, jingle once, sfx off, board place/capture. `tool/check.sh` passed. **The sound picks were chosen without listening**; the owner picks from a listening page. Fix (owner, 2026-12-14: no sound on the iPhone): iOS refused `mixWithOthers` with the `ambient` session, and the failure turned sound off for the session. Now plain `ambient`; test failed first. On the owner's iPhone (staging, all four branches combined in `../suuuperxo-combined`) sounds play once silent mode is off. Owner chose: stay quiet on silent. Not verified: Android, latency on a slow phone.
  - Fix (review, 2026-12-14): Android reuses a fixed 2–3 native players per sound instead of leaking one per play; they are freed when Sound effects is turned off or the plugin fails. Android plays as game audio with no audio focus; iOS stays plain ambient. A reopened online result no longer replays its jingle. Tests failed first, then passed; tool/check.sh passed. Not verified on an Android device.
- [x] Daily puzzles (`feat/puzzles`, uncommitted): new feature `lib/features/puzzles/`. Generator seeded by the date (`puzzleGeneratorVersion` 1); exact, node-counted solver, so the same puzzle on every phone; unique first winning move; win in 2 Monday to Thursday, 3 Friday to Sunday; you always play X. Any move that keeps the forced win counts; the solver answers with the most stubborn reply. Try again, Hint (a hinted solve does not count), streak, earlier days back to 2026-12-14. Home links to it next to How to play (a full card pushed Home below the nav bar at 390×844). Generation on an isolate; 400 days checked, slowest ~1 s on desktop JIT. Tests: determinism and two pinned days, uniqueness and exact length, judging, streak calendar maths, controller, screen flow, overflow at 320×568 with 1.3× text. Renders looked at: Home, start, hint, solved, missed. Not verified: on a device, generation time on a slow phone.
  - Review fixes (`fix(puzzles)`, each with a failing test first): a hint is stored per day (`puzzles.hinted_v1`), so leaving and reopening the day can no longer erase it and a hinted day is never marked solved (store test, controller test that disposes and reopens the day); puzzle numbers count calendar days in UTC (failed under `TZ=America/New_York` with 2027-03-14 and 03-15 both #91; passes there and in Australia/Sydney, plus a two-year walk); the generator uses its own SplitMix64 (`PuzzleRandom`, first outputs for seed 0 pinned to the published values), `puzzleGeneratorVersion` 2, pinned days re-pinned after a 400-day sweep (unique first move, no faster win, solvable); a solved earlier day no longer says a new puzzle comes tomorrow (screen test). `tool/check.sh` passed (`SKIP_FUNCTIONS=1`). Not verified: generation time on a phone (slowest of 400 days 2 to 3 s on a desktop under heavy load).
- [ ] After analytics merges: `puzzle_start`/`puzzle_solved` events.
- [ ] Owner decides: should solving a past day extend the streak? Today it does.
- [ ] Owner: listen and pick sounds, test each branch on a phone, then say which to commit.

# Onboarding: a coached first game (2026-12-12 to 13, `feat/board-turn-and-theme`, committed 2026-12-13 at the owner's request)

Owner's designer friend: did not understand how the game works, was confused why the bot can play anywhere; "the test game should be better than onboarding, look at chess". Owner approved: coached first game and free-move explanations in every game; practice puzzles later. "Don't commit until I test it."

- [x] `game/domain/coach.dart`: `coachNote(game, last, previous)` gives what the last move did (board won or tied, was it a free move and why) and where the next player may play (sent to a board, or free because a board is finished). Tests first.
- [x] Every match (local, bot, online): the free-move bubble names the cause ("Free move! The center board is finished…", "Bot was sent to the finished left board…", "Bot played anywhere because…"). Online rooms only keep the last move, so a friend's free move is explained while it is theirs.
- [x] First launch: the scripted `TutorialScreen` is replaced by `CoachedGameScreen`, a real game against the easy bot (Ola, or Exo for an Ola player). Tip card above the board, goal line, arrow from the played cell to the board it sends the other side to, Hint (hard bot search, rings a cell), Undo, Skip. Ola waits 1.6 s per move so tips can be read. Finishing or skipping marks onboarding done (analytics once).
- [x] Removed the tutorial script, its strings and its `knownExceptions` entry.
- [x] Verified: domain, copy, splash and match-screen tests; a splash test caught `onFinished` writing a provider during build (now deferred). Overflow walk at 320×568 with 1.3× text. Renders in `build/screens/coach_*.png` and `free_move_*.png` looked at.
- [x] Run on the iPhone 17 Pro simulator (dev, fresh install, 2026-12-13): coach, arrow, Ola's pause and Hint work. It found two problems, both fixed with a failing test first:
  - The app-wide banner showed over the first launch (old bug, since `e831c7f`). go_router announces the first route mid-build, so the banner frame saw an empty location and treated it as a menu. An empty location now means no banner.
  - With a hint showing, the arrow turned the hint's colour and crossed the ring. A hint now replaces the arrow, and the ring pulses inside its cell.
- [x] How to play (owner, 2026-12-13: friend still found it unclear; wants to open the coach again). `/how-to-play` from a Home link and a Settings row: four rules, each on a still board (three in a row, the send arrow, a free move into a won board, three boards in a row), and "Practice with Ola", which opens the coached game at `/how-to-play/practice`. Skip or Home goes back. No banner on either. Verified: navigation tests (Home → rules → practice → back, Settings → rules → back), banner test, no overflow at 320×568 with 1.3× text, renders `build/screens/how_to_play*.png` looked at.
- [x] Playtest batch 2 (owner, 2026-12-13). Verified by tests and on the iPhone 17 Pro simulator unless noted:
  - The coach arrow stops just inside the edge of the board it sends to, so it no longer points at that board's middle cell (`arrowEnds`, tested for all 72 cell/board pairs; seen on device).
  - Ola no longer answers on a timer in the practice game (owner: 3 s was still too fast). After your move she shows Waiting and the middle button becomes Next; she plays only when tapped. Undo takes your move back while she waits. Tests: still waiting after 30 s with the tip up, Next makes her think and answer, Undo while waiting; render `build/screens/coach_you_sent.png` looked at.
  - First launch no longer forces the coached game: the splash (redrawn in the current look: logo, Exo and Ola) leads to "Know how to play?" with Learn (rules) or "I know how to play" (Home). Either sets the onboarding flag. The coached game is practice only. Tests: splash and welcome flows; seen on device in Arabic.
  - Arabic (`app_ar.arb`, written by a delegated agent, not reviewed by a native speaker). English stays the fallback (`preferred-supported-locales`), iOS lists both languages, RTL layout with the board and logo kept left to right. Tests: same keys and placeholders, German phone gets English, board and logo not mirrored. Seen on device: welcome, rules, practice. Not checked on device: Home, Locker, Settings, rooms, results in Arabic; Android.
  - Locker preview: no more clipped corners (the board rounds itself; outer clips removed everywhere), the page fits above the banner by sizing the board to the space, and the tap hint is plain text beside Reset. Seen on device: Arctic White mini and full board, Forest.
  - The bottom banner strip takes the theme's screen colour in matches, and light themes get dark status bar icons. Test for the status bar; both seen on device on Arctic White.
  - Fix (owner reached turn 27 with no end, and Ola stuck on "Thinking…"): no board had finished, so the free-move lesson never came. Practice now also ends after eight of your moves, shown on your turn. "Thinking", the hint and its spinner are tied to the position they started in; clearing them from an effect during build was dropped by Flutter. Tests: Ola not thinking after she answers (failed before the fix), the eight-move end with every board still open.
  - Practice ends after the lessons (owner chose this, 2026-12-13): once a send, a move where you were sent, a finished board and a free move have all happened, a "You've got it!" panel replaces the buttons: Play for real (Home) or Keep practicing (coach off, Ola answers by herself). Tests: each lesson from real positions; the panel appears only after the tenth move of a game that shows them all; Keep practicing hides the coach and Ola stops waiting; Play for real goes Home; no overflow at 320×568 with 1.3× text. Render looked at. Not checked on the simulator (needs a long hand-played game).
  - Undo only for 5 s after your own move, in bot matches, Pass & play and practice (owner, 2026-12-13: undo felt unfair). The button counts down "Undo (5)"…, then locks until your next move, also after an undo. Tests: the countdown, a new move restarting it, closing after an undo, a bot match locking after 5 s with the bot's reply in between, practice locking.
  - Per-app language (owner, 2026-12-13): Settings → Language with Phone default, English and العربية, stored on the device. Android 13+ also lists the app under the system's App languages (`locales_config.xml`); iOS already did (Settings → Apps → suuuperXO → Language, seen on the simulator). Tests: picking Arabic turns Settings Arabic and RTL and is stored; a picked language beats the phone and Phone default hands back; unknown stored values follow the phone; the picker, iOS and Android list the same languages as the ARB files.
  - Not done: AdMob's consent dialog stays in English (Google's form).
- [x] Playtest batch 3 (owner, 2026-12-13):
  - Arabic reviewed by Codex: Ola is female, so her own lines are feminine ("أنا جاهزة، وأنت؟"), and every `{name}` line is worded so it fits Ola, Exo or a friend of either gender (no ICU gender select needed). 58 strings changed, also for meaning and consistent terms. Codex also flattened seven plural messages into "عدد الأدوار: 15"-style labels; those were put back to the proper Arabic plural forms. Still wants a native speaker.
  - Practice games stay out of Stats (`startGame(countsInStats: false)`). Tests: the controller does not record such a game; a practice game that ends records nothing (both failed first).
  - On a light theme a disabled button is a pale pill, not dark navy (`LightSurface`, set by `MatchSurface`). Test: pale on Arctic White, unchanged on the dark theme (failed first).
  - Fix: `android:localeConfig` had also been pasted onto a launcher-icon `<activity-alias>`; removed.
  - Android emulator (Pixel 8 Pro, API 36, dev debug, fresh data): welcome screen, Home, Settings → Language → العربية turns the app Arabic; the system's App languages page lists English and العربية. No consent form: UMP reported `gdprApplies: 0` there.
  - Consent form question (owner: "other apps just depend on the native popup"): Android has no system ad-consent popup. Google's form appears only where its EU consent policy applies (EEA, UK, Switzerland); Google requires a certified consent platform there, so it stays. On iOS, the screen before Apple's tracking prompt is AdMob's published IDFA explainer, which the owner can unpublish in AdMob if Apple's prompt alone is wanted (then the app must ask for tracking itself).
  - Fix (seen on the Android emulator in Arabic): Home's speech bubble stayed on the right while Arabic moved Ola to the left, so her feminine line seemed to come from Exo. The bubble is now placed by direction. Test: the bubble sits nearest Ola in English and Arabic (failed in Arabic first).
- Not verified: on an Android phone; a full game to the end on a device; Arabic strings after the review on a device.
- [x] Build 7 (1.0.0+7, owner asked 2026-12-13): prod AAB and IPA in `work/release/`. `flutter build appbundle` hit the JDK 17 lint crash, so the AAB and release APK were built with Gradle on JDK 21+. AAB signed with the upload key (70:D3…), versionCode 7. Release APK launched on the emulator: Home, How to play, a practice move with Next and Ola's answer, no crash; real ads "Account not approved yet".
  - Play: Codex created Alpha release `1.0.0 (7) — How to play, practice, Arabic` with release notes and sent it for review alone (status "Changes in review", no warnings).
  - [x] TestFlight: uploaded 2026-12-13 with `xcodebuild -exportArchive` (destination upload, build number left at 7) after the owner signed in to Xcode again; "Uploaded prod, EXPORT SUCCEEDED". Warnings only: no dSYMs for the prebuilt Firebase, AdMob and gRPC frameworks. Not yet checked: processing in App Store Connect, or adding build 7 to Friends.
- [x] App Store header (2026-12-13, owner asked): `work/store-screenshots/src/header.html`, `render.sh header` → `out/appstore-header/universal.png` (5244×2950, 16:9, opaque) and `wide.png` (3840×1646, unused). Codex attached universal.png as the 1.0.0 Header with "Use header asset in search results" on; survived a reload. ASC Preview: board and mascots intact on iPhone, iPhone Duo and iPad, never under the name or Get button. Not submitted.
- [ ] Owner: Add for Review was blocked by China mainland compliance rows (Security Assessment, AI content). Suggested: remove China mainland in Pricing and Availability (no game licence or ICP number), or answer No to both.

# Board: whose turn, clean joins, theme owns the screen (2026-12-12, `feat/board-turn-and-theme`)

Owner (tester feedback): "sometimes he doesn't know it's his turn", suggestion: board in the player's colour. Owner: the grid joins look cheap (lines poke through between rounded boards and past the edge), and a light theme on the navy screen looks wrong: the theme should define the entire space.

- [x] Turn: the legal board(s) take the mover's colour (border + light tint) instead of the theme's fixed amber, and a frame round the whole board in the mover's colour while the game runs. Works for bot, pass & play and online (colours come from `markColorsProvider`).
- [x] Joins: drop the line painter. The nine boards become rounded tiles with an even gap on a slightly darker groove, so nothing crosses at the joins or overhangs the edge.
- [x] Theme owns the match screen: `BoardThemeDefinition` gets `screen` plus text, muted and highlight colours. Game and room match screens use them; on a light screen the mascots and side marks use the board marks (the chrome colours are for dark surfaces).
- [x] Contrast contract moves with it: marks 3:1 on the tint of either mover, legal tint visible, screen text 4.5:1, mascot colours 3:1 on the theme's screen.
- [x] Tests first: mover-coloured legal board and frame, screen background per theme. Then renders of every theme to look at.
- [x] Verified: new widget tests failed first (no mover colour, no `screen`), now pass; tint strength is per theme (`legalTint`: 16%, Arctic 12%) because no single alpha keeps Neon's magenta visible and Arctic's marks at 3:1. `tool/check.sh` passes. Looked at renders of the dark and Arctic match screens.
- Not verified: on a phone; the room (online) screen only through tests.

# App Store submission prep (2026-12-12, `feat/hide-remove-ads`)

Owner: Apple has no tester gate, so prepare App Store review. Remove the "coming soon" ad-removal card (payments come next), and make professional store screenshots.

- [x] Locker no longer shows "Remove ads — coming soon" (App Review 2.1 rejects placeholder features). Test written first and seen failing. The card comes back with the real purchase.
- [x] `test/screens/store_screens_test.dart` (`SCREENS=1`) renders real screens at iPhone 6.9" (1290×2796) and iPad 13" (2064×2752), plus the board and mascots on transparent backgrounds, into `build/store/`.
- [x] Compositions in `work/store-screenshots/src/{phone,tablet}.html`, rendered by `work/store-screenshots/render.sh phone|tablet` to `out/iphone` and `out/ipad`: 6 each, opaque PNG, exact sizes checked with `sips`. Copy checked against the app: only Bloo and Pixel unlock, online uses anonymous sign-in, stats are local.
- [x] Play set added: `render.sh android` → `out/play` at 1290×2293 (Play allows at most 2:1) with an Android frame.
- [x] Codex: App Store Connect 1.0.0 now has the 6 iPhone images in the 6.9" ("Dynamic Island, large display") slot, old 6.1"/6.3" set removed, and 6 iPad 13" images; version still Prepare for Submission. Play main listing has the 6 phone images ("Don't label assets"), sent for review as "Change Phone screenshots". Play's earlier batch (build 5 on Alpha, Ads, Data safety, Advertising ID, testers) had been published by then.
- [x] Build 6 (1.0.0+6): IPA uploaded with `xcodebuild -exportArchive` (destination upload, Xcode's account); TestFlight showed it Processing. AAB built, versionCode 6 checked in the merged manifest. Both copied to `work/release/`. AAB not uploaded to Play.
- [x] `flutter pub get` did not refresh `flutter.versionCode`; Gradle now fails when it disagrees with `pubspec.yaml`.
- [x] AdMob (Codex, read-only): account approved, ad serving enabled, payment profile complete, no policy issues. Both apps "Requires review · Limited ad serving · Add store to lift limit": app review needs a public store listing. app-ads.txt: no ad requests yet. Privacy & messaging page did not load, so consent message status is unverified.
- [ ] Owner: tracking prompt looks bad. The IDFA explainer is AdMob's message (styled in the AdMob console); Apple's alert is native, only its purpose string is ours. Needs a screenshot to tell which.
- [ ] When build 6 finishes processing: attach it to 1.0.0 and submit for App Store review, with a review note on where the tracking prompt appears (needs owner's go).
- [ ] After each store goes public: link the AdMob app to its listing.

# Build 4 (2026-12-12, `feat/build-4`)

- [x] Version 1.0.0+4. App changes since build 3: Settings → Delete online data, on-brand snackbars, and production ads.
- [x] Production ads: `AdConfig` gives prod release builds the real interstitial units (test units everywhere else), the prod native App IDs are real, and Settings → Privacy shows Ad privacy choices when UMP requires it. Unit and widget tests cover each.
- [x] Snackbars float as a sticker: raised card, ink border, rounded corners (`AppTheme.theme.snackBarTheme`).
- [x] The delete row is announced as a button.
- [x] Launch screens: both platforms still had Flutter's template, a white screen before the dark app. iOS: the storyboard is now plain `#1A1D3A` (`AppTheme.canvas`) and the 1×1 placeholder `LaunchImage` set is removed. Android: `LaunchTheme` and `NormalTheme` use a single `@color/launch_background`, so Android 12+'s system splash uses it too. A plain colour, not a logo: Apple recommends launch screens resemble the first frame, and the app icon is player-chosen.
- [x] `assetlinks.json` lists Play's app-signing certificates for `com.zg0ul.suuuperxo` (`C4:00…AB:60` from Console's Digital Asset Links snippet, `FB:53…98:E7` current classical) next to the upload key. The post-quantum key isn't used for APK signature checks.
- [x] Codex (owner-approved each step): published AdMob's EU and US consent messages for both apps; Play Ads declaration Yes, Data safety with AdMob's data types (collected and shared for analytics, advertising, fraud prevention) and the Advertising ID purposes saved; build 4 AAB staged as Alpha release "1.0.0 (4) — ads, in-app deletion". Publishing overview holds these unsent. "Version 1.0 does not contain ads." removed from App Review notes.
- [x] Demo on the Android emulator (profile build, Google test units): the interstitial plays after Menu on the result screen and returns Home. The EU consent form did not appear under UMP's debug EEA geography ("not required"), probably because the message had just been published. Retest.
- [ ] Associate both AdMob apps with their store listings once public, so AdMob app review can start. Until approved, real requests get no fill.
- [ ] Verify on devices: no white flash at launch, and an https invite link opens the Play-installed app.

# Build 5 (2026-12-12, `feat/banner-ads`)

Owner, after seeing the demo: "we want a banner of course", on menus and during matches; on iOS, ask for tracking (ATT).

- [x] Version 1.0.0+5.
- [x] `AdBannerFrame` in `main.dart`'s router builder: one standard 320×50 banner (owner found the large adaptive one too big). Owner's layout: at the top on menus, at the bottom in a match with space above it (`bannerPlacementFor`, from the top-most route, because `uri` only names the base location under a pushed `/game`); off in `/splash` (onboarding). The screen is keyed, so moving or hiding the banner never rebuilds the navigator.
- [x] Codex created "Bottom banner" units (Android `…/1450894911`, iOS `…/2237683772`) and published the iOS IDFA explainer. `NSUserTrackingUsageDescription` added.
- [x] Tests: banner ids per flavor, `adsAllowed` only after consent and never when removed, the frame keeps the safe area and the screen's state when it hides.
- [x] Emulator (profile build, test units): banner at the top of Home, at the bottom of a match below Undo/Menu with a wide gap, and back at the top after Quit to Menu with no errors; the board keeps its full width.
- [x] Codex: build 5 replaced build 4 in the Alpha draft (build 4 deactivated); App Privacy published and verified after reload; build 5 uploaded to TestFlight and added to Friends (status Testing); Play's four changes sent for review (status "Changes in review").
- [x] Release APK launched on the Android emulator before upload: real banner and interstitial requests answered "Account not approved yet", no crash.
- [ ] Device check on iOS: IDFA explainer, then Apple's prompt, then ads.

# Store testing submissions (2026-12-11)

Codex did this through Computer Use in the owner's Chrome and Xcode, with the owner's approval at each legal or credential step.

- [x] **Play:**
  - Ads set to No.
  - Build 1.0.0 (3) uploaded from `work/release/suuuperxo-prod-1.0.0-3.aab`: versionCode 3, API 24+, target 36, mapping and native symbols attached.
  - Alpha release 1 is named `1.0.0 (3) — first closed test`, with tester notes.
  - 16 changes sent for review. After a reload the track shows Active, release in review, and App content says "You're all caught up".
- [x] **Play Data safety, submitted.** Account creation is "Other", described as: "An anonymous guest account is created automatically the first time a player uses online play through Firebase anonymous sign-in. It uses a random user ID, with no name, email or password." Deletion URL https://suuuperxo.zg0ul.com/delete-account/.
  - Data types, all collected, not shared and not ephemeral:
    - User IDs: optional, App functionality and Account management.
    - Approximate location: required, Analytics.
    - Crash logs and Diagnostics: required, Analytics.
    - App interactions: required, App functionality and Analytics.
    - Other user-generated content (gameplay): optional, App functionality and Analytics.
    - Device or other IDs: required, Analytics.
  - Encryption in transit: Yes. Advertising ID: Yes, Analytics only.
  - **Update once build 4 ships:** in-app deletion was not claimed for build 3.
- [x] **Apple App Privacy, published:**
  - All categories are linked to the user, none are used for tracking, and none for advertising.
  - Coarse Location → Analytics.
  - Gameplay Content, Device ID and Product Interaction → Analytics and App Functionality.
  - User ID, Crash Data and Other Diagnostic Data → App Functionality.
  - The listing description's ads sentence was removed. Review notes end "Version 1.0 does not contain ads."
- [x] **Apple signing and TestFlight:**
  - Apple Distribution certificate created (`82BD03B9…8AE4`).
  - `flutter build ipa --flavor prod --release` produced 1.0.0 (3), uploaded through Xcode Organizer and processed.
  - Upload warnings: missing dSYMs for 11 Google/Firebase frameworks, and Flutter's default launch image.
  - An empty Internal group was created, plus the external **Friends** group (`60651d4f-84b1-40c3-99a4-132fd01506ba`). Build 3 was submitted for Beta App Review, with What to Test saved.
- [ ] Invite testers to Friends once Apple approves the beta, and share the Play opt-in URL once the closed test is published.
- [ ] Replace the default iOS launch image before App Store review.

Play app signing is "In use", and nothing was changed. SHA-256 fingerprints:
- Current classical key: `FB:53:99:CE:48:DB:41:10:56:9E:97:84:B4:45:22:92:F5:DD:00:08:AC:D6:A3:B1:32:CC:53:E1:F8:14:98:E7`.
- Post-quantum key: `F0:FC:C1:5F:7D:42:EB:01:F2:68:2C:A3:24:EE:FA:59:9F:8C:F9:1E:B2:9B:05:8F:0F:15:F2:83:49:33:A5:E1`.
- Console's Digital Asset Links snippet: `C4:00:CA:4C:EC:33:8E:01:FD:21:20:10:BA:4E:64:AD:0C:BF:8D:29:66:2E:0E:E4:8B:A7:B5:DE:BF:83:AB:60`.

Check which of these belong in `website/.well-known/assetlinks.json` before redeploying.

# In-app data deletion (2026-12-11, `feat/data-deletion`)

Owner chose: being signed in as the guest is the verification, so deletion is a Settings button. Version 1.0 ships without ads.

- [x] `deleteMyData` callable (`functions/src/accounts.ts`): closes and purges every room the player is in, deletes their results, receipts, rate-limit counters and the Auth user, and nulls their ID in opponents' result copies. Safe to repeat.
- [x] Emulator tests (`functions/test/accounts.emulator.test.ts`): everything above, others' data untouched, repeat and unsigned calls. Suite 14/14.
- [x] App: Settings → PRIVACY → Delete online data → confirmation sheet → server deletion, sign-out, local session cleared. A phone with no online session reports nothing to delete without signing in. Provider and widget tests; the widget tests were seen failing first.
- [x] Website deletion and privacy pages describe the in-app path; architecture, guide, roadmap and functions guide updated.
- [x] `tool/check.sh`: 340 Flutter tests (35 skipped), analysis clean, 20 Functions tests.
- [x] Room cleanup deployed to `suuuperxo-dev` (all 13 Functions updated).
- [x] Deployed to dev and production. Production `game-runtime` got custom role `playerDataDeletion` (only `firebaseauth.users.delete`). Live smoke on both: a closed room is due in 24.00 h; `deleteMyData` returns deleted, then the account lookup gives USER_NOT_FOUND. The first run on each project hit the new function's startup access delay. That left 2 orphan guests on dev, which can't be removed without their tokens, and 2 on prod, removed with `deletePlayerData` using the owner's CLI login. An unrelated prod guest (created 20:17 UTC, likely Play pre-launch testing) was left alone.
- [ ] Ship a build with the button (1.0.0 build 4 or later) before store release review. Build 3 in the stores predates it.

# Seven-day room cleanup (2026-12-11, `feat/room-cleanup`)

The privacy page promises that live room state, invite records and command receipts are removed within seven days after a room closes. Owner approved starting this release blocker.

- [x] Every close path (leave, waiting/finished expiry) stamps `dueAtMs = closedAt + 24h` instead of clearing it; leaving an already-closed room records a receipt without re-closing or postponing the purge.
- [x] The existing one-minute sweep purges closed rooms whose `dueAtMs` passed: receipts in batches, then room, invite (only if it still points at that room) and late receipts in one transaction that rechecks the room.
- [x] Emulator tests (`functions/test/cleanup.emulator.test.ts`): close stamps the purge time, a second leave keeps it, purge waits for the time, skips open rooms, removes room/invite/receipts, keeps results, other rooms and a reused invite code, is idempotent, and the sweep triggers it.
- [x] Client: a watched room that is gone (missing, or `permission-denied` because rules check members) maps to `RoomError.closed`, shows "The room is closed." with Back to Home and no Reconnect, and is dropped from Resume. Tests were seen failing first.
- [x] Updated `docs/architecture.md`, `docs/how-it-works.html` and `functions/AGENTS.md`; the privacy page text already matches.
- [x] `tool/check.sh` passes: 333 Flutter tests (35 skipped), analysis clean, 20 Functions tests. Emulator suite: 12/12, including 5 new.

Approach: reuse `dueAtMs` and its sweep, so no new scheduled Function or index (receipts are queried on `receipt.roomId`, an automatic single-field index). 24h grace keeps receipts for retries and the result readable; sweep outages have six days of margin.

Not verified or not covered: nothing deployed, so production behaviour (index, runtime identity deleting documents) is untested. Rooms closed before this deploys have `dueAtMs: null` and stay (dev only; production test data was already removed). `joinRoom`'s expired-room branch writes and then throws, so its close is rolled back; the sweep's expiry closes those rooms instead. Rate-limit counters and per-player results belong to the deletion-request work.

# Apple and Firebase setup (2026-12-11)

Owner authorized Apple setup, use of the existing Firebase project, and automatic billing cutoff. Use the exact name `suuuperXO`, without a `Production` suffix. Production is Firebase project `suuuperxo` (number `211187181566`); every cloud command used an explicit project. Dev/staging remain on `suuuperxo-dev`. Later authorization covered only the three website files published through PRs #12–#14; app/backend changes remain uncommitted and no production store build was uploaded/submitted.

- [x] Register and verify the Apple App ID and correct its description.
- [x] Create the App Store Connect record named `suuuperXO`; save supported metadata, review contact, screenshots, age rating, privacy URLs, free pricing and beta information without submitting a build.
- [x] Register Android and iOS apps (`com.zg0ul.suuuperxo`) in the owner's `suuuperxo` Firebase project and retrieve their native SDK configurations.
- [x] Configure Firestore, rules and gameplay/timer Functions in `europe-west1`; verify the owner's existing anonymous Auth and billing link without replacing them.
- [x] Integrate production native/Dart configurations and telemetry flavor routing; preserve dev/staging and non-blocking offline startup.
- [x] Configure the project-only USD 10/calendar-month budget, validated notification handler and separate game/billing runtime permissions; leave billing enabled.
- [x] Verify live guest play, participant reads and a Cloud Tasks timeout; remove only the recorded smoke-test data/accounts and verify removal.
- [x] Run focused tests, required project checks, production native builds and independent reviews; record limitations.
- [x] Create the AdMob account, payment profile and both platform app/interstitial registrations; save consent-message drafts and publish the website verification file.
- [ ] Finish AdMob approval/store association/crawler checks, in-app consent controls and device verification; finalize both stores' privacy declarations against the release build.
- [ ] Implement/verify promised seven-day room cleanup, verified deletion within 30 days and the in-app guest-ownership/request path before release.
- [ ] Launch-test production builds and invite links on devices; prepare signed store artifacts, production TestFlight distribution and Play closed-test release.

Approach: reuse the current backend and flavor boundaries with no new dependencies. The standard `firebase` binary is incompatible with this CPU; use `npm exec --yes --package=firebase-tools@15.38.1 -- firebase ...`. Browser work used Computer Use in the owner's Chrome session. Native Chrome View → Force Reload This Page resolved App Store Connect's stale/blank routes.

Apple: registered App ID `com.zg0ul.suuuperxo`, team `9T5A8JHLQQ`, identifier resource `GMAX37J8M9`, Associated Domains enabled, exact description `suuuperXO`. Created App Store Connect record `6846118685` with matching SKU/bundle and English (U.S.). Version 1.0.0 remains Prepare for Submission with manual release selected. Saved descriptions/keywords/support/marketing/copyright, owner-provided private review contact, no reviewer credentials required, subtitle `Ultimate Tic-Tac-Toe`, Games → Board/Strategy, and licensed third-party content rights. Age questionnaire includes planned ads and frequent skill-based contests, with other listed content/capabilities absent; Apple calculated 13+ in 172 regions, regional exceptions and older-OS 12+, with an Afghanistan/Morocco restriction notice. Country eligibility is configured for all 175 regions; regional/compliance requirements still govern actual availability. No China-specific attestations/filing information were invented.

Apple assets: generated eight opaque PNGs from existing Flutter fixture renders (not device captures): `work/app-store/iphone/` at 1206×2622 and `work/app-store/ipad/` at 2064×2752, each gameplay/home/locker/results. Capture tests passed after per-test platform overrides; temporary fixture source files were removed. Parent inspected representative phone/tablet images and independently checked PNG dimensions/color type. Apple accepted four screenshots in each slot; navigated away/back and verified both saved counts and filenames. No AI labels were applied. Privacy policy and privacy-choices/deletion URLs are saved, but the App Privacy questionnaire is unfinished/unpublished. Production TestFlight description, feedback email, public URLs, reviewer contact and no-login instructions are saved; no build or external group exists yet.

Firebase core: Android `1:211187181566:android:f49005ab97deef5ce7c2af` and iOS `1:211187181566:ios:5153b5ef4224ba4fe7c2af` are registered as `suuuperXO`. Parent checked IDs and byte-identical generated config copies. Default Firestore Native is in `europe-west1`, with the repository rules deployed. Anonymous Auth, billing and Analytics were already enabled/linked by the owner. All twelve gameplay/timer Functions plus `capBilling` are active on Node 22 in `europe-west1`, min instances zero. Artifact Registry `gcf-artifacts` has a seven-day image cleanup policy, separate from the still-missing room-data cleanup.

Cost control: budget `9eeef12f-fe17-4d99-83b1-e96a0d994d5f` is USD 10 per calendar month/current spend and filters only project `211187181566`. Only the Billing publisher can publish to its `budget-alerts` topic. `capBilling` validates budget ID/USD before unlinking billing when reported actual cost exceeds budget; billing remains enabled, and no real detachment or synthetic over-budget message was sent. Reporting can lag and overshoot USD 10; this is not a hard maximum bill. Manual relink/recovery and source budget-ID dependency are documented in `docs/environments.md`.

Financial boundary review found and resolved the initial shared-identity risk: all game/timer executions now use `game-runtime`, with datastore/event-receiver project roles and resource-scoped queue enqueue, self-actAs and finalizer invocation. `billing-cutoff` has only project get/deleteBillingAssignment plus its own invocation grant. The game runtime cannot publish budget alerts, invoke the cutoff or impersonate it. The deadline invoker is declared in source so redeployment preserves the queue/service grants. Fresh round-two review and live metadata reads found no material correctness issue; separate platform/build identity roles were left intact.

Live verification: two new anonymous users created/joined a room, read it as participants, started a match, submitted a move, reached a 30-second Speed timeout and left. Two ledger-matched tasks produced finalizer HTTP 204 at 17:49:38/39 UTC, with no sweep in the interval. Earlier queue denials shortly after policy application were followed by this successful controlled retry; IAM propagation is supported, not conclusively proven. Retry cleanup removed 12 recorded documents/two test users, with independent absent/404 reads and no matching tasks remaining. Prior failed-run cleanup was also verified. Evidence: `/tmp/suuuperxo-firebase-setup/{retry-timeline,smoke-retry-clean-verified}.log`.

Client integration contract and checks:
- [x] Test prod project/app routing and the existing release/debug telemetry policy first; observe failures, then preserve dev/staging and unknown/null behavior.
- [x] Copy exact Android/iOS SDK files, add prod Dart options and allow prod through the room-client boundary.
- [x] Enable normal prod native config/Crashlytics processing and retain unawaited telemetry startup.
- [x] Add only the `prod` alias; default remains `suuuperxo-dev`, with no `firebase use` or legacy config overwrite.
- [x] Update environments/architecture docs with current configuration, cost control and release blockers.
- [x] Fix independent review's unsupported-platform fallback with a failing test, then reject web/non-Android/non-iOS targets; focused seven tests pass. Web guard was inspected, not browser-executed.
- [x] Final `tool/check.sh`: 331 Flutter tests pass, 35 skipped; analysis clean; 20 Functions tests pass with lint/type checks. Seven deadline emulator tests pass using an explicit demo project. Emulator host Node 24 differs from deployed Node 22.
- [x] Production iOS simulator SDK compile and signed Android release APK build succeed; embedded IDs/configs and Android upload certificate match. Neither artifact was launched.

Build evidence: `.fvm/flutter_sdk/bin/flutter build ios --debug --flavor prod --simulator --no-pub` produced `build/ios/iphonesimulator/Runner.app`; Gradle `:app:assembleProdRelease` with JDK 21 produced `build/app/outputs/flutter-apk/app-prod-release.apk`. Both are `com.zg0ul.suuuperxo`, 1.0.0 (3), with the exact production Firebase app IDs. APK v2 signature verifies against documented SHA-256 `70:D3…B8:99`. Gradle executed the Crashlytics mapping task, but its normal log does not prove remote upload or skip. Logs: `/tmp/suuuperxo-firebase-integration/{ios-prod-simulator-build,android-prod-release-build,final-check}.log`. Runtime/telemetry delivery, device invite links, iOS distribution signing and store artifacts remain unverified. The generated iOS analytics flag was preserved; no claim of actual native Analytics collection was made.

AdMob account creation is verified after the owner's reload. Owner explicitly approved the AdSense/AdMob agreement, account `zg0ul.contact@gmail.com`, Jordan (permanent payment country), and customized suggestions off. Owner completed the payment profile; parent verified AdMob Home now says Your payment profile is complete and Your account isn't approved yet. Account review is pending, and both apps still require production store associations for app review. No private review phone or invented address was reused for this new destination.

- [x] Create separate unpublished Android/iOS registrations, each named `suuuperXO`; do not associate either with the staging listing.
- [x] Create one `Between matches` interstitial for each platform, with an AdMob cap of one impression per user per 10 minutes; standard image/rich-media/video formats, no third-party mediation bidding, default optimized/all-price floor.
- [x] Prepare the exact publisher verification file, Docker COPY and allowlist; document activation prerequisites. The subsequent website publication is recorded below; native ad configuration remains unchanged.
- [x] Save the European consent draft for both apps with the public privacy URL, English, EEA/UK/Switzerland targeting and Consent/Manage options/Do not consent (refusal available in every targeted region). No consent message published.
- [x] Save `suuuperXO US privacy` as a draft for both apps, English (U.S.), opt-out enabled, targeting all current/future supported US states. Verified both message lists show Draft; ad-partner settings and in-app consent withdrawal/US privacy options remain unfinished.
- [x] Owner completes payment profile; verify the saved completion status without recording private billing details.
- [ ] Associate the production store listings once available and obtain app/account review.
- [x] Publish `app-ads.txt` through dev → staging → main and verify the exact publisher line at the public URL.
- [ ] Verify AdMob crawler status, finalize consent/ad-partner/ATT configuration and in-app privacy options, then activate/test real production IDs before release.

Verified AdMob IDs: Android app `ca-app-pub-5540822569369217~1690054714`, unit `ca-app-pub-5540822569369217/1498483028`; iOS app `ca-app-pub-5540822569369217~7189793401`, unit `ca-app-pub-5540822569369217/3320324447`. Google's displayed app-ads.txt snippet was copied exactly to `website/app-ads.txt`: `google.com, pub-5540822569369217, DIRECT, f08c47fec0942fa0`. Parent checked the bytes, Dockerfile, deny-by-default allowlist and nginx root path. `git diff --check` passes. Docker's daemon is unavailable, so local container HTTP/MIME behavior was not tested; the public file's contents were subsequently verified as recorded below, while AdMob crawler verification is pending. Production ads still request nothing, with test native App IDs retained until readiness checks are complete.

AdMob's blank Privacy & messaging module was diagnosed through Chrome's visible DevTools console: Google consent scripts failed with `net::ERR_BLOCKED_BY_CLIENT`. Owner approved temporarily changing uBlock Origin Lite from Basic to No filtering only on `admob.google.com`; the module immediately loaded. After saving the drafts, restored and verified `basic On this website`, closed diagnostics, and handed the payment-profile form to the owner. The owner subsequently completed it, as verified above; the agent did not enter or submit private legal/payment details. Browser zoom was restored; temporary marketing/identifier and Finder Applications tabs were closed, preserving requested console tabs and the original Downloads tab.

Follow-up after owner payment setup: inspected European consent account defaults (common ad-partner list, no additional ad-source auto-add, no consent syncing or special-feature opt-in enabled). Kept those consent settings unchanged pending app privacy work. Changed the account maximum ad-content rating from Mature Audiences to Teens for the declared 13+ audience; verified Teens, MA ads are blocked and Save disabled after saving. Reused the approved temporary site exception for these checks, then restored and verified Basic again.

Website publication complete after explicit authorization to commit/push/promote only `website/app-ads.txt`, `website/Dockerfile`, and `website/.dockerignore` through dev → staging → main. Temporary Git indexes preserved the current checkout/index; no worktree was created. T3's PR create rejected a branch not checked out in a worktree and pushed nothing, so HTTPS/gh created the PRs and each was linked immediately. Verified three-file diffs, file-blob equality across promotion targets, mergeability and no unresolved threads before merging:

- Dev: https://github.com/zg0ul/suuuperXO/pull/12, source `632268e8224707e7cb5380a5466fb8775799af20`, merged as `dd19d9f5dd7e1ddaac38ead8a6af478e8e62b8a0`; Flutter, Functions and GitGuardian checks passed.
- Staging: https://github.com/zg0ul/suuuperXO/pull/13, source `a709e5788a48faab98191a3d32eafadd6c00a591`, merged as `594cc92e02bc2468be4f32b81f623a274e462cea`; its GitGuardian check passed.
- Main: https://github.com/zg0ul/suuuperXO/pull/14, source `e34c103b55c7bd8ce11e50b2dcac4b5f7f4fc9f7`, merged as `ad7264bdb8946bbc6ac8a8eedf22237f16a7030b`; its GitGuardian check passed.

The live URL initially returned 404 while deployment caught up, then Computer Use in Chrome verified `https://suuuperxo.zg0ul.com/app-ads.txt` displays exactly `google.com, pub-5540822569369217, DIRECT, f08c47fec0942fa0`. AdMob's crawler status is still unverified and requires the production store associations. Removed the task's three release branches only after confirming zero commits beyond their merged target and no worktree association; current checkout/index remained unchanged. Closed the temporary public-file inspection tab. App/backend changes and the feature checkout's copies of these website files remain uncommitted; no store builds uploaded. PR #12's watch was stopped after merging.

# Play Console production preparation (2026-12-11)

This section records the initial Play-only checkpoint. Apple, Firebase, AdMob and website work completed afterward is recorded above.

- [x] Inspect the existing Play Console app, package, and remaining production checklist using Computer Use.
- [x] Create the separate production draft after owner approval; save a clearer staging-name draft.
- [x] Complete the 10 supported setup tasks, including the store listing, and verify saved state.
- [x] Reuse the existing tester lists on the production app's Alpha closed track; configure country eligibility.
- [x] Remove all asset AI labels at the owner's direction and verify the icon and banner flags after reopening their saved details.
- [x] Save the supported data-safety answers as an unfinished draft; record remaining release blockers.
- [ ] Prepare Apple production App ID/App Store Connect record for `com.zg0ul.suuuperxo`, signing/Associated Domains, iOS Firebase/AdMob configs, App Privacy and production TestFlight distribution. Keep the existing staging record.
- [ ] Configure and verify production Firebase, AdMob IDs/consent, and the policy's deletion/cleanup behavior; finalize data safety against the actual release build.
- [ ] Build, launch-test and upload a current production AAB; publish the closed test and have at least 12 distinct testers opt in continuously for 14 days before applying for production.

Initial approach: compare the live checklist with release scope, privacy commitments, and build configuration; verify each saved step in the console. No Git writes or Firebase changes occurred at this initial checkpoint; later explicitly authorized work is recorded above.

Production app: `suuuperXO`, package `com.zg0ul.suuuperxo`, Console app ID `4973377485134193360`, English (US), Game, Free. Owner explicitly approved Google's two creation declarations and IARC's separate terms. Final dashboard check shows **10/11 setup tasks completed**: privacy, reviewer access (no login required), ads (owner confirmed planned interstitials), content rating, 13+ target audience, government/financial/health declarations, Board category/public contact details, and store listing. IARC status is Completed: ESRB Everyone, PEGI 3. App review submission and build upload were not performed.

Listing: short/full descriptions, existing 512px icon, new `work/play-store/feature-graphic.png` (1024x500, RGB, no alpha), and four existing app captures (`home`, `locker`, `match_dark`, `result_win`). Console accepted the assets and shows Ready to send for review. The icon and banner were initially labeled, then both labels were removed at the owner's instruction. After saving, reopened each asset's Details: "This asset was generated or edited with AI" is unchecked (Value 0) for both. The listing uses "Don't label assets"; screenshots were never labeled. Banner dimensions/alpha checked with `sips`; fresh visual review found no material issues. Brand philosophy: `work/play-store/design.md`.

Tester transfer preparation: saved `friends & family` (5 entries) and `zg0ul` (2 entries) on Alpha track `4701048727504574395`, with `suuuperXO@zg0ul.com` for feedback and worldwide country eligibility. Track reports Select countries and Select testers completed; dashboard shows 2/5 closed-test tasks completed but locked until app setup is finished. No release exists, and 0 testers are opted in. Reserved opt-in URL: `https://play.google.com/apps/testing/com.zg0ul.suuuperxo`; Console disables it until a test release is published. Existing testers must opt in again and install the separate package; list counts may overlap and do not establish 12 distinct testers. Staging remains available for existing testers; only its name `suuuperXO Staging` was saved as a listing draft, so the app directory still shows its older name.

Data safety: saved an unfinished Step 2 draft with collection/sharing = Yes and encryption in transit = Yes. Account-creation classification, data types, usage/handling and final declaration remain unfinished. Official Firebase and AdMob disclosure pages were read in the browser. Installed `google_mobile_ads` 9.2.0 uses Android Ads SDK 25.5.0, matching Google's disclosure read during setup: IP/general location, product interactions, diagnostics/crash/performance information, device/account identifiers, TLS encryption; Firebase Auth generates/stores a UID and collects IP for security, with HTTPS transport. Do not finalize merely from SDK dependency names: native telemetry/consent behavior and the promised seven-day cleanup/30-day deletion handling still need verification. Production Firebase was absent at this initial checkpoint and is now configured above; production ads remain disabled. No old production AAB was uploaded.

Both public privacy/deletion pages loaded in Dia with the December 10, 2026 policy; support email and HTTPS website were saved in the production listing. Browser checks at this checkpoint confirmed 10/11 setup, 2/5 closed-test setup, 0 opted-in testers, the 12-testers/14-continuous-days gate, and disabled Apply for production. Only task notes and store artwork had changed at that stage. Subsequent backend deployment, tests/builds, Apple setup and website publication are recorded above; privacy-operation implementation and mobile production runtime remain unverified.

Initial Apple inventory found only `suuuperXO Staging` (app ID `6846018222`). The separate production record `suuuperXO` (`6846118685`) and production Firebase client registrations were created later, as recorded above. Platform-specific signing, privacy forms and tester invitations remain separate. External TestFlight's first build requires beta review; Google's 12-testers/14-days gate is specific to Google Play.

# New logo and choosable app icons (2026-12-11)

- [x] Zoom is the default icon (iOS, Android, website favicon); Pop and Board can be chosen in Settings
- [x] One SVG master per icon, rendered by `tool/build_icons.swift`
- [x] Checked on the iPhone 17 Pro simulator (debug) and a Pixel 8 Pro emulator (release)
- [x] Upload the 512 px icon to the production Play Console listing (recorded in release preparation above)
- [ ] Ship a new build with the icon choices to testers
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

## X posts for suuuperXO (2026-12-13)

- [x] Check teaser research, game details and release status.
- [x] Draft a retrospective series with media, tester and launch options.
- [x] Verify post lengths, assets and release gates. Keep everything unpublished.

Verified 22 drafts (maximum weighted length 262), 12 unique media files, embedded attachment bytes and ZIP integrity. Reviewed clip frames and puzzle position. tool/check.sh passed. Browser clipboard behavior and live store URLs were not tested. Nothing published.

## r/iosgaming Developer Saturday video (2026-12-19)

- [x] Check the thread requirements and Apple's public release information.
- [x] Replay a legal Classic match and render a short, captioned tactical puzzle with the game's board and mascots.
- [x] Check the solution, review the rendered frames and audio, validate the exports and run the project checks. Keep the video unpublished.

The 19-second MP4, looping GIF and draft comment are in `work/reddit-showcase/`. The replay checked all 38 opening moves with GameRepository, then tapped both continuations through MetaBoardWidget. B gives O a win. A forces O's only reply and X wins. Both files decoded fully. Reviewed frames from each export and measured the stereo track at −16.0 LUFS and −1.1 dB true peak. `tool/check.sh` passed with 691 Flutter tests, 131 skipped and 36 Functions tests passed. No device recording, Reddit upload or publication. The comment attachment options for the owner's account were not verified.

# FigCraft evaluation (2026-12-21)
- [x] Verify official CLI and file boundaries. Project registrations superseded and removed.
- [x] Exercise persistence, simultaneous writers, headless endurance and per-process costs.
- [x] Rebuild Home, Arcade and a match, compare with Flutter and refine. Review three original directions at mobile sizes.
- [x] Deliver editable sources, previews, workflow, verdict and verification gaps. No production edits.
- [x] Superseding scope. Install once per user, verify client working directories and repository isolation, add a shared skill and exercise a disposable unrelated project.

At e073786 with concurrent unrelated app changes, tool/check.sh passed (709 Flutter tests, 131 skipped, 36 Functions tests). The capture suite passed 35 tests. FigCraft 0.21.0 passed the 24 operations, eight reopened PNG comparisons and two short unattended runs. Both providers discovered the user skill and correct roots. See evaluation for artifacts, costs and rollback.

Review follow-up. Idle discovery no longer creates a temporary writable root. A fresh-repo probe left design/ absent until first use. Added bounded replies, notification handling and child cleanup. A child ignoring termination was reaped in 5.34 seconds. The tracker and designs are uncommitted.
- [ ] Before unattended reliance, verify a real display-off, locked, remote T3 session. Awake-only tests cannot establish this.
- [ ] Before claiming every T3 project works, exercise new-project authoring in fresh T3 chats for each provider. Codex app-server isolation passed. Claude connected in the temporary repo but T3 prevented cross-project delegation. Desktop assessment rejected the unnotarized app. Recheck before attached use.

## One FigCraft document per project (2026-12-21)
- [x] Update the shared skill to use one native document, pages for alternatives, milestone saves, one writer and optional Git history.
- [x] Preserve the source designs, merge the current and Arena screens with shared masters, then compare all eight exports after reopening.
- [x] Update the index, verification script and cross-laptop instructions. Leave app work and Git history alone.

At 7f82fdc, [the merged file](../design/screens/suuuperXO.figcraft) reopened in native MCP with six pages and no repairs. Verification matched all eight screen hashes, 328 linked instances and no orphans. In a disposable copy extracted from the transfer ZIP on this Mac, changing the primary master updated seven screen instances with labels and widths preserved. Original sources are under design/.runs/merge/. Other laptop and live editor refresh were not tested. Skill validator passed. tool/check.sh passed with 716 Flutter tests, 131 skipped and 36 Functions tests on the shared checkout.

## Complete app design coverage and next features (2026-12-21)
- [x] Inventory Flutter routes, nested views and main modal states. Extend the existing document on page 03 with editable frames, then check references, component links and reopened exports.
- [x] Plan upcoming UI on page 04 from the current release tracker and roadmap. No production changes.
- [x] Require future UI and FigCraft sync in agent rules. Add a coverage check and index. Verify the final working file and project checks.

At 7f82fdc plus the local Settings and Support ID work, coverage maps 18 screen classes and the router fallback to 76 current frames. [Next features](../design/NEXT.md) maps 11 proposals. Native MCP reopened the 9,343-layer document with no repairs. Verification reproduced 90 indexed PNGs including three experiments and found 1,751 linked instances, zero orphans. Reviewed native exports and compared representative Flutter references. Transient feedback, OS surfaces, all combinations of states, RTL and device sizes were not exhaustively matched.

The original coverage check missed nested screens, edits within an existing source and banner placement. Added recursive Screen discovery and a review record for visible inputs. The six regression tests and offline check passed. tool/check.sh passed with 717 Flutter tests, 131 skipped and 36 Functions tests. The final banner regression was also checked separately. The review record includes the working tree's existing uncommitted Settings, localization and support_id_row.dart changes. Keep these changes together when integrating or re-review against the intended checkout. Nothing committed.

## Workspace cleanup (2026-12-22)
- [x] Moved superseded local files to the Trash (folder `suuuperxo-cleanup-2026-12-22`): FigCraft scratch runs, prod builds 1.0.0 (3) to (6), the first store screenshots in `work/app-store/`, logo drafts and the duplicate X posts ZIP. Older entries above still name some of these paths.
- [x] `work/` is now ignored by Git. It holds the store screenshot generator, the Play graphics, build 1.0.0 (7) and unpublished posts, so it has no backup in the repo.
- [x] Removed the eight merged worktrees and their local branches, and cleared `build/` and Flutter's build cache. Saved first, in `work/`: the 1.1.0 (11) archive with its dSYMs and IPA, and the Reddit video sources (`reddit-showcase/source.zip`, zipped so the analyzer skips them).
- [x] Trimmed `design/` to the FigCraft file, `DESIGN.md` and `NEXT.md` at the owner's request. The previews, reports, scripts and screen coverage check named in the entries above are gone, and `tool/check.sh` no longer checks the design.
