# Environments, builds and distribution

## Flavors

| | dev | staging | prod |
|---|---|---|---|
| App name | suuuperXO Dev | suuuperXO Staging | suuuperXO |
| App ID (iOS bundle / Android package) | `com.zg0ul.suuuperxo.dev` | `com.zg0ul.suuuperxo.staging` | `com.zg0ul.suuuperxo` |
| Firebase project | `suuuperxo-dev` | `suuuperxo-dev` (shared for now) | `suuuperxo` |
| iOS scheme / configs | `dev` / `*-dev` | `staging` / `*-staging` | `prod` / `*-prod` |

All three install side by side on one device.

- **Android:** `productFlavors` in `android/app/build.gradle.kts`. The launcher label comes from the `appName` manifest placeholder.
- **iOS:** each flavor has its own scheme and `Debug-`, `Release-` and `Profile-` configurations. They use the `ios/Flutter/<Config>-<flavor>.xcconfig` files and the Podfile mapping. `PRODUCT_BUNDLE_IDENTIFIER` and `APP_DISPLAY_NAME` are set for each configuration.
- **Dart:** `FirebaseRoomClient.cloudOptionsFor(appFlavor)` picks the Firebase project. An unknown or missing flavor throws instead of falling back to dev data. Offline play never touches Firebase.
- Dart picks the Firebase app per flavor from `lib/firebase_options.dart` (`DefaultFirebaseOptions.forFlavor`). The native config files exist for Crashlytics and are the same apps (see below).

## Firebase apps, Crashlytics and Analytics

Dev and staging share project `suuuperxo-dev` for now, but use separate apps so their crashes and events never mix. Prod uses project `suuuperxo`. The older "suuuperxo (android/ios)" apps are legacy and unused.

| Flavor | Platform | App ID |
|---|---|---|
| dev | Android `com.zg0ul.suuuperxo.dev` | `1:9303332921:android:c8099ebddf33b20d0395e8` |
| dev | iOS `com.zg0ul.suuuperxo.dev` | `1:9303332921:ios:d1026afe912e5bc90395e8` |
| staging | Android `com.zg0ul.suuuperxo.staging` | `1:9303332921:android:bd7ca6b8cc8728200395e8` |
| staging | iOS `com.zg0ul.suuuperxo.staging` | `1:9303332921:ios:c484096fa6d6cd610395e8` |
| prod | Android `com.zg0ul.suuuperxo` | `1:211187181566:android:f49005ab97deef5ce7c2af` |
| prod | iOS `com.zg0ul.suuuperxo` | `1:211187181566:ios:5153b5ef4224ba4fe7c2af` |

- **Config files:** Android `android/app/src/<flavor>/google-services.json`; iOS `ios/config/<flavor>/GoogleService-Info.plist`, copied into the bundle by the Xcode "Copy Firebase Config" run script (keyed on the configuration suffix). These are client identifiers, not secrets. The google-services and Crashlytics Gradle plugins are applied for all flavors.
- **Production config:** `android/app/src/prod/google-services.json` and `ios/config/prod/GoogleService-Info.plist` are the generated configs for the production apps above.
- **Startup:** `initTelemetry()` (`lib/core/telemetry/crash_reporting.dart`) runs unawaited from `main`, for known flavors, so offline play and the first frame never wait on the network. Online play shares the same init through `ensureFirebaseInitialized`.
- **Crashlytics:** `FlutterError.onError` and `PlatformDispatcher.onError` report to Crashlytics. Collection is on for known flavor release builds. Debug builds are off unless you pass `--dart-define=FORCE_CRASHLYTICS=true`. Unknown flavors are always off (`crashCollectionEnabled`). Not collected when `FIREBASE_EMULATOR_HOST` is set.
- **Analytics:** `appAnalyticsProvider` returns an `AppAnalytics` (no-op for unknown flavors and tests). Events fired before Firebase finishes initializing are dropped. Reports need Google Analytics linked to the Firebase project (Project settings → Integrations); as of 2026-12-14 the config files show no measurement ID for any flavor.

  | Event | Parameters | Sent by |
  |---|---|---|
  | `match_start` | `mode` (classic, speed, practice), `opponent` (same_device, bot, online), `difficulty` (bot only) | `GameController` on start and Play again; `RoomController` once per match, when first seen live with at most one mark (reopening a room mid-match sends nothing) |
  | `match_end` | `mode`, `opponent`, `outcome` (win, loss, draw; same device: x_won, o_won, draw), `moves`, `reason` (board_win, draw, timeout, resign) | Once per match: an undo and a second finish never repeat it; online, once per seat (expired matches are not sent) |
  | `practice_complete` | | The practice game's "You've got it!" panel |
  | `room_created` | `mode` | Create Room succeeded |
  | `room_joined`, `invite_shared` | | Join succeeded; the share sheet returned |
  | `ad_shown`, `theme_applied {theme}`, `onboarding_complete` | | Interstitial shown; board theme equipped; first-launch choice made |
- **See a tester's crash:** install a dev or staging release build, crash it (or throw in a debug-only menu with `FORCE_CRASHLYTICS=true`), reopen the app, and look in Firebase console, project `suuuperxo-dev`, Crashlytics, then pick the dev or staging app. The report arrives on the next launch. Analytics DebugView needs `adb shell setprop debug.firebase.analytics.app <package>` (Android) or `-FIRDebugEnabled` (iOS).
- **Production verification:** authenticated API calls exercised guest play, a Speed deadline and a participant Firestore read. A signed Android release APK and iOS simulator SDK build compile with the correct production configs. Device launch, iOS distribution signing and end-to-end telemetry still need verification. Server cleanup, deletion and guest verification remain release blockers (see [architecture](architecture.md#what-is-stored)).
- **App Check debug token:** debug builds use the App Check debug providers. On first online play the app logs a debug token (Xcode console or `adb logcat`, search "App Check debug token"). Add it in Firebase console, App Check, the app's menu, Manage debug tokens. Until server enforcement is on, a missing token changes nothing. Release builds use DeviceCheck (iOS) and Play Integrity (Android); register each app under App Check before enforcing.
- **Apple key files (`.p8`):** Apple lets you download each one once, so keep track of where they live. The App Check DeviceCheck key `V8GGB5Q6PM` (team `9T5A8JHLQQ`) is in `~/Documents/keys/apple/` on the owner's Mac, and should also go in the owner's password manager. The App Store Connect upload key `JM4CM84594` is in `~/.appstoreconnect/private_keys/`. The In-App Purchase key `AADM2AMZAJ` lives only in RevenueCat: no local copy was found on 2026-12-20, so if it's needed again, revoke it and create a new one. Never commit or print a key file.

## Production backend and cost control

Project `suuuperxo` (number `211187181566`) has anonymous Authentication and a default Firestore Native database in `europe-west1`. The deployed rules allow participants to read their rooms and players to read their results; clients cannot write. The twelve gameplay and timer Functions and `capBilling` run in `europe-west1` on Node.js 22. Production gameplay uses the dedicated `game-runtime` service account; `capBilling` uses a separate `billing-cutoff` account. The game identity's task enqueue and invocation permissions are scoped to the deadline queue and services. The `gcf-artifacts` deployment repository has a seven-day image cleanup policy; this does not implement room-data cleanup.

The project-only Cloud Billing budget is **USD 10 per calendar month**, based on current spend, with budget ID `9eeef12f-fe17-4d99-83b1-e96a0d994d5f`. It publishes updates to the `budget-alerts` topic. `capBilling` validates that ID and USD before unlinking billing when reported actual spend is greater than the budget. Billing updates are delayed: spend can exceed USD 10, and the cutoff is not a guaranteed spending limit. Unlinking billing stops online services; the cutoff itself has not been tested by unlinking billing.

After a cutoff, inspect the current month's spend and address the cause before manually relinking the billing account in Google Cloud. If reported spend remains over the threshold, a later notification can shut the project down again. Decide whether to adjust the budget or wait for the next period, and account for delayed or out-of-order notifications: either choice can leave an older over-budget message in flight. Then verify billing, the Functions, Firestore, Authentication and a real online match. If the budget is replaced, update the expected budget ID in `functions/src/billing.ts` and its tests before deploying; do not remove the notification validation to make recovery work.

**Every build and run needs `--flavor`.** Plain `flutter run` fails on purpose.

## App icons

Players choose between three launcher icons in Settings: Zoom (the default), Pop and Board.

- **Masters:** `assets/icon/{zoom,pop,board}.svg`. After editing one, run `swift tool/build_icons.swift` (macOS) to redraw every iOS and Android size. Do not edit the generated PNGs, and do not use `flutter_launcher_icons`: it would overwrite the setup below.
- **iOS:** one icon set per icon in `Assets.xcassets`. The alternates are listed in the `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES` build setting. iOS shows its own alert after a change.
- **Android:** one `activity-alias` per icon in `AndroidManifest.xml`; `LauncherIcons.kt` enables exactly one. Android closes the app when its launcher entry changes, so `IconChangeActivity.kt` makes the change and reopens the app. **Never rename a published alias**, or the app disappears from players' home screens.
- The system remembers the choice, so the app stores nothing.
- The Play Console listing icon (512 px) is uploaded by hand.

## Run locally

```sh
flutter run --flavor dev                     # against suuuperxo-dev
flutter run --flavor dev --dart-define=FIREBASE_EMULATOR_HOST=127.0.0.1   # against local emulators
```

Emulator runs use a second Firebase app named `emulator`, because Crashlytics' native config already claims the default app.

## Build

Android release builds need **JDK 21 or newer**. AGP 9 lint crashes on 17 with `NoSuchMethodError: List.removeLast`. If Flutter picks up an older Android Studio JBR, either point Flutter at a newer JDK (`flutter config --jdk-dir <jdk21+>`) or build through Gradle:

```sh
flutter build appbundle --flavor staging --release
# or, without changing the global Flutter JDK:
(cd android && JAVA_HOME=$(/usr/libexec/java_home -v 21+) ./gradlew bundleStagingRelease)
# → build/app/outputs/bundle/stagingRelease/app-staging-release.aab

flutter build ipa --flavor staging --release   # needs a distribution certificate (see below)
```

Gradle alone takes the version from the git-ignored `android/local.properties`, which `flutter build` refreshes from `pubspec.yaml` but `flutter pub get` does not. `android/app/build.gradle.kts` stops the build when the two disagree; run any `flutter build` once (or fix `flutter.versionCode` by hand) after bumping the build number.

**Launch the release build on an emulator before every upload.** Code shrinking runs only in release, so a debug build cannot show what it breaks. Fixes go in `android/app/proguard-rules.pro`.

```sh
(cd android && JAVA_HOME=$(/usr/libexec/java_home -v 21+) ./gradlew assembleStagingRelease -Ptarget-platform=android-arm64)
adb -e install -r build/app/outputs/flutter-apk/app-staging-release.apk
```

## Android signing

- The upload keystore lives **outside the repo** at `~/.keys/suuuperxo/upload-keystore.jks`. A backup copy of its `key.properties` is in the same folder. **Back both up in your password manager.** Losing the upload key means a Play support reset.
- `android/key.properties` (gitignored) points Gradle at it. Without that file, release builds fall back to debug keys, and Play rejects those on upload.
- Upload certificate SHA-256: `70:D3:44:06:78:28:57:B2:80:FA:23:64:42:D1:CA:6C:9F:28:0C:C2:02:F2:FD:2A:B9:20:BD:BD:5C:D4:B8:99`
- Use Play App Signing (the default). Google holds the app signing key, and this file is only the upload key.

## Distributing staging

### Google Play (internal testing)

1. The Play Console app for `com.zg0ul.suuuperxo.staging` exists (draft, named "SuuuperXO"). Play ties each listing to one package, so staging and prod are separate Console apps.
2. Complete the minimum declarations Play requires before testing: app access, ads, content rating, target audience and data safety.
3. Open **Testing → Internal testing**, create an email-list tester group and add your friend's Google account.
4. Upload `app-staging-release.aab`. Bump `version:` in `pubspec.yaml` (`+build`) for every upload.
5. Send the friend the opt-in link from the Internal testing page.

### TestFlight

1. Done 2026-12-11: App ID `com.zg0ul.suuuperxo.staging` (team `9T5A8JHLQQ`) with Associated Domains, and the App Store Connect record "suuuperXO Staging".
2. Signing: this Mac has the *Apple Distribution* certificate (serial `C0E734…`, expires 2027-12-11). Staging's App Store profile for it is "suuuperXO Staging App Store" (created 2026-12-16). For prod, check the profile first or create one the same way.
   - Uploads use the App Store Connect API key **JM4CM84594** (App Manager), not Xcode's Apple ID sign-in, which expires every few days.
   - Its file is in `~/.appstoreconnect/private_keys/`. Never print it or commit it.
   - The key is not allowed to use cloud-managed certificates, so export with **manual** signing.
3. Run `flutter build ipa --flavor staging --release --build-number=<n>`. Then upload the archive:

   ```sh
   xcodebuild -exportArchive -archivePath build/ios/archive/Runner.xcarchive -exportPath /tmp/upload \
     -exportOptionsPlist <plist: method app-store-connect, destination upload, signingStyle manual,
                          signingCertificate "Apple Distribution", provisioningProfiles {bundle id: profile name}> \
     -authenticationKeyPath ~/.appstoreconnect/private_keys/AuthKey_JM4CM84594.p8 \
     -authenticationKeyID JM4CM84594 -authenticationKeyIssuerID 7806c6a7-4762-415c-8f53-75916e476c55
   ```

   The owner's tester account is in the staging app's **Internal** group, which does not get every build automatically. Add each new build to it.

   **Always archive through `flutter build ipa --flavor …`, never directly from Xcode.** The Dart flavor is baked into the shared `ios/Flutter/Generated.xcconfig` by the last CLI build. An Xcode archive of the `staging` scheme silently ships whichever flavor the CLI built last.
4. Export compliance is pre-answered: `Info.plist` sets `ITSAppUsesNonExemptEncryption=false`, because the app uses only standard HTTPS.
5. **External testers** (your friend, any Apple ID) need a TestFlight Beta App Review for the first build, usually within a day. **Internal testers** must be users on your App Store Connect team.

The production Apple bundle ID is `com.zg0ul.suuuperxo`, under team `9T5A8JHLQQ`. Its App Store Connect record is ID `6846118685`, named `suuuperXO`.

## Invite links

Each flavor owns one path on `suuuperxo.zg0ul.com`: `/join/CODE` (prod), `/staging/join/CODE`, `/dev/join/CODE`.

- **Android** verifies the link at install time against `website/.well-known/assetlinks.json`. It lists the upload key (70:D3…) for prod and staging, both Play App Signing keys (current 81:AC…, previous B7:F6…) for staging, Play's prod signing keys (classical FB:53…, plus C4:00… from Console's Digital Asset Links snippet; never the post-quantum F0:FC…), and this Mac's debug key for dev. The same two prod keys are the SHA-256 fingerprints on the prod Firebase Android app, which App Check's Play Integrity provider needs. Check a phone with `adb shell pm get-app-links <package>`.
- **iOS** reads `website/.well-known/apple-app-site-association` through Apple's CDN, which can lag a deploy by up to a day. The App ID needs the Associated Domains capability: staging and prod have it; the dev App ID is not registered yet.
- Without the app, the same link opens `website/join/index.html`, which shows the code.

## Troubleshooting

- `Gradle task assembleDebug failed … specify a flavor` / iOS `scheme Runner not found`: add `--flavor dev|staging|prod`.
- The lint `NoSuchMethodError … removeLast` means the build ran on JDK 17. See Build above.
- CocoaPods "did not set the base configuration": each `ios/Flutter/<Config>-<flavor>.xcconfig` must include its matching `Pods-Runner.<config>-<flavor>.xcconfig`. Re-run `pod install` after changing configurations.
- An online "Play Together" error in a prod build should be investigated against the production Firebase project and its deployed services.

## In-app purchases (RevenueCat)

Two one-time products, **Remove Ads** (`com.zg0ul.suuuperxo.remove_ads`, $2.99, entitlement `no_ads`) and **Supporter Pack** (`com.zg0ul.suuuperxo.supporter_pack`, $5.99, entitlements `supporter_pack` and `no_ads`). Both sit in RevenueCat's `default` offering as packages `remove_ads` and `supporter_pack` (`lib/features/store/domain/store_ids.dart`).

| Build | RevenueCat key |
|---|---|
| dev, staging, **debug** (iOS) | The **Test Store** key: purchases succeed with a RevenueCat test dialog, no money and no Apple account |
| prod, any build (iOS) | The **iOS App Store** key. Debug and TestFlight builds buy in Apple's sandbox; only an App Store release charges |
| Android; dev or staging **profile** or **release** | None: the store is hidden. RevenueCat aborts any natively Release-compiled iOS build (profile included) that uses a Test Store key, so it is only ever in debug builds |

- **Where the keys live:** consts in `lib/features/store/data/store_config.dart` (public SDK keys, safe to commit). The iOS App Store key was filled in on 2026-12-16. "prod iOS has a RevenueCat key" in `test/features/store/store_config_test.dart` fails if it is ever emptied. An empty key hides the store and is logged, and is never replaced by another key.
- **Test Store:** use it to try buying, Ask to Buy-style pending and failures without Apple. Its purchases do not appear in App Store Connect.
- **Offline play** never waits on RevenueCat: what the player owns comes from Apple's signed record on the phone (see `docs/architecture.md`, Store).
- **Before submitting a build with purchases:** both products need an App Store Connect review screenshot and the Paid Applications agreement; the privacy page and App Privacy answers must list purchase data (see `website/privacy/`). The first purchases go in the same review submission as a new app version. The version page has no section for them: add each purchase to the submission as its own item (`inAppPurchaseVersion` in the App Store Connect API).

## Ads (AdMob)

- **Interstitials** between matches: at most one per 3 finished matches and at least 10 minutes apart (`lib/features/ads/interstitial_policy.dart`).
- **One bottom banner** for the whole app (`AdBannerFrame`, mounted in `main.dart`): a standard 320×50 banner, centered on a full-width strip: at the **top** on every screen with a header (menus, How to play, the daily puzzle), so the back button stays put, at the **bottom** in a match (`/game`, `/room/…`) and the practice match with a 24 pt gap above it, and off in onboarding (`/splash`). `bannerPlacementFor` in `lib/app/banner_placement.dart` decides from the top-most route; `adsMayStartOn` beside it is stricter, so the consent form never opens in How to play or a puzzle. The banner is laid over the pages, and each page keeps clear of it on its own edge (`BannerSpace` in `lib/app/`, added to every route in `router.dart`), so a page never moves while another replaces it. A new route over the tabs must be wrapped in `_page` there. A tall bottom sheet needs `useSafeArea: true` to stop below the ad. The same ad moves between the two edges without reloading, and stays hidden for the half second the page transition takes. It loads once ads have started (first menu after a finished match) and consent allows them, reserves no space until an ad has loaded, takes over that edge's safe area while it shows, hides while the keyboard is open, and retries a failed load after a minute. No rewarded ads. `adsRemovedProvider` (the `no_ads` entitlement, see In-app purchases) is the single switch for ad removal; when it is on, AdMob is never initialized.
- **Only a prod release build requests real ads.** dev, staging, and debug or profile prod builds always use Google's official test units, hard-coded in `AdConfig.forFlavor`. They cannot be changed at runtime. Emulators are AdMob test devices automatically; on a physical phone running a prod release build, never tap your own ads.
- **Production IDs:** Android app ID `ca-app-pub-5540822569369217~1690054714` (`admobAppId` in `build.gradle.kts`), interstitial `ca-app-pub-5540822569369217/1498483028`, banner `ca-app-pub-5540822569369217/1450894911`; iOS app ID `ca-app-pub-5540822569369217~7189793401` (`ADMOB_APP_ID` in `ios/Flutter/*-prod.xcconfig`), interstitial `ca-app-pub-5540822569369217/3320324447`, banner `ca-app-pub-5540822569369217/2237683772`. Each interstitial unit has an AdMob cap of one impression per 10 minutes; banners use Google-optimized refresh. Until AdMob approves the account and apps, real requests get no fill; the app then simply continues without an ad.
- **Ad revenue in RevenueCat:** needs AdMob → Settings → **Impression-level ad revenue** turned on; without it AdMob never tells the app what an ad earned. It is sent only where the build has a RevenueCat key, so not on Android yet. Debug builds count as sandbox: look in RevenueCat → Ads with "Sandbox data" on.
- **Before real ads serve:** the payment profile is complete and AdMob account approval is pending. Associate each app with its production store listing when available to start app review. The account maximum ad-content rating is Teens, matching the 13+ audience. `website/app-ads.txt` is published and its exact publisher line was verified at `https://suuuperxo.zg0ul.com/app-ads.txt`; AdMob crawler verification remains pending.
- Consent uses the UMP flow bundled with google_mobile_ads. The consent form, the tracking prompt and the first ad request wait until the player has finished a match and is back on a menu; later launches start them on Home. Ads load only if `canRequestAds()`. Where the consent message requires it (EEA, UK, Switzerland), Settings → Privacy shows **Ad privacy choices**, which reopens the form; withdrawing consent drops the preloaded ad and stops requests. AdMob's European and US privacy messages are published for both apps (2026-12-12). On iOS, UMP then shows AdMob's published **IDFA explainer** and Apple's tracking prompt, using `NSUserTrackingUsageDescription` in `Info.plist`; App Privacy declares tracking accordingly.
