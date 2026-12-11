# Environments, builds and distribution

## Flavors

| | dev | staging | prod |
|---|---|---|---|
| App name | suuuperXO Dev | suuuperXO Staging | suuuperXO |
| App ID (iOS bundle / Android package) | `com.zg0ul.suuuperxo.dev` | `com.zg0ul.suuuperxo.staging` | `com.zg0ul.suuuperxo` |
| Firebase project | `suuuperxo-dev` | `suuuperxo-dev` (shared for now) | **none yet: online play refuses to start** |
| iOS scheme / configs | `dev` / `*-dev` | `staging` / `*-staging` | `prod` / `*-prod` |

All three install side by side on one device.

- **Android:** `productFlavors` in `android/app/build.gradle.kts`. The launcher label comes from the `appName` manifest placeholder.
- **iOS:** each flavor has its own scheme and `Debug-`, `Release-` and `Profile-` configurations. They use the `ios/Flutter/<Config>-<flavor>.xcconfig` files and the Podfile mapping. `PRODUCT_BUNDLE_IDENTIFIER` and `APP_DISPLAY_NAME` are set for each configuration.
- **Dart:** `FirebaseRoomClient.cloudOptionsFor(appFlavor)` picks the Firebase project. An unknown flavor or `prod` throws instead of falling back to dev data. Offline play never touches Firebase.
- Dart picks the Firebase app per flavor from `lib/firebase_options.dart` (`DefaultFirebaseOptions.forFlavor`). The native config files exist for Crashlytics and are the same apps (see below).

## Firebase apps, Crashlytics and Analytics

All in project `suuuperxo-dev` (dev and staging share it for now, but use separate apps so their crashes and events never mix). The older "suuuperxo (android/ios)" apps are legacy and unused.

| Flavor | Platform | App ID |
|---|---|---|
| dev | Android `com.zg0ul.suuuperxo.dev` | `1:9303332921:android:c8099ebddf33b20d0395e8` |
| dev | iOS `com.zg0ul.suuuperxo.dev` | `1:9303332921:ios:d1026afe912e5bc90395e8` |
| staging | Android `com.zg0ul.suuuperxo.staging` | `1:9303332921:android:bd7ca6b8cc8728200395e8` |
| staging | iOS `com.zg0ul.suuuperxo.staging` | `1:9303332921:ios:c484096fa6d6cd610395e8` |
| prod | none | none, everything below is off |

- **Config files:** Android `android/app/src/<flavor>/google-services.json`; iOS `ios/config/<flavor>/GoogleService-Info.plist`, copied into the bundle by the Xcode "Copy Firebase Config" run script (keyed on the configuration suffix; prod has no file and the script skips). These are client identifiers, not secrets. The google-services and Crashlytics Gradle plugins are applied for all flavors, but their prod tasks are disabled in `android/app/build.gradle.kts`. The "Upload Crashlytics dSYMs" iOS script also skips without a plist.
- **Startup:** `initTelemetry()` (`lib/core/telemetry/crash_reporting.dart`) runs unawaited from `main`, only for dev/staging, so offline play and the first frame never wait on the network. Online play shares the same init through `ensureFirebaseInitialized`.
- **Crashlytics:** `FlutterError.onError` and `PlatformDispatcher.onError` report to Crashlytics. Collection is on only for dev/staging release builds. Debug builds are off unless you pass `--dart-define=FORCE_CRASHLYTICS=true`. Prod and unknown flavors are always off (`crashCollectionEnabled`). Not collected when `FIREBASE_EMULATOR_HOST` is set.
- **Analytics:** `appAnalyticsProvider` returns an `AppAnalytics` (no-op for prod, unknown flavors and tests). Events: `match_start {mode, opponent, difficulty?}`, `match_end {mode, opponent, outcome, moves, reason?}`, `ad_shown`, `theme_applied {theme}`, `onboarding_complete`; `opponent` is `same_device|bot|online`. Events fired before Firebase finishes initializing are dropped. The API is not wired into screens yet.
- **See a tester's crash:** install a dev or staging release build, crash it (or throw in a debug-only menu with `FORCE_CRASHLYTICS=true`), reopen the app, and look in Firebase console, project `suuuperxo-dev`, Crashlytics, then pick the dev or staging app. The report arrives on the next launch. Analytics DebugView needs `adb shell setprop debug.firebase.analytics.app <package>` (Android) or `-FIRDebugEnabled` (iOS).
- **Prod release blocker:** create a prod Firebase project, register `com.zg0ul.suuuperxo` (both platforms), add its config files, an options entry in `firebase_options.dart`, and remove the prod task-disabling in Gradle.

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
2. Only an *Apple Development* identity is installed on this Mac. Let Xcode create the distribution certificate (Xcode → Settings → Accounts → Manage Certificates → +, or automatic signing during archive).
3. Run `flutter build ipa --flavor staging --release`, then upload `build/ios/ipa/*.ipa` with Transporter or `xcrun altool`. **Always archive through `flutter build ipa --flavor …`, never directly from Xcode.** The Dart flavor is baked into the shared `ios/Flutter/Generated.xcconfig` by the last CLI build. An Xcode archive of the `staging` scheme silently ships whichever flavor the CLI built last.
4. Export compliance is pre-answered: `Info.plist` sets `ITSAppUsesNonExemptEncryption=false`, because the app uses only standard HTTPS.
5. **External testers** (your friend, any Apple ID) need a TestFlight Beta App Review for the first build, usually within a day. **Internal testers** must be users on your App Store Connect team.

## Invite links

Each flavor owns one path on `suuuperxo.zg0ul.com`: `/join/CODE` (prod), `/staging/join/CODE`, `/dev/join/CODE`.

- **Android** verifies the link at install time against `website/.well-known/assetlinks.json`. It lists the upload key (70:D3…) for prod and staging, both Play App Signing keys (current 81:AC…, previous B7:F6…) for staging, and this Mac's debug key for dev. **Before prod ships on Play, add its Play App Signing key**, or links will open the browser. Check a phone with `adb shell pm get-app-links <package>`.
- **iOS** reads `website/.well-known/apple-app-site-association` through Apple's CDN, which can lag a deploy by up to a day. The App ID needs the Associated Domains capability: staging has it; prod and dev App IDs are not registered yet.
- Without the app, the same link opens `website/join/index.html`, which shows the code.

## Troubleshooting

- `Gradle task assembleDebug failed … specify a flavor` / iOS `scheme Runner not found`: add `--flavor dev|staging|prod`.
- The lint `NoSuchMethodError … removeLast` means the build ran on JDK 17. See Build above.
- CocoaPods "did not set the base configuration": each `ios/Flutter/<Config>-<flavor>.xcconfig` must include its matching `Pods-Runner.<config>-<flavor>.xcconfig`. Re-run `pod install` after changing configurations.
- An online "Play Together" error in a prod build is expected until a production Firebase project exists.

## Ads (AdMob)

- Interstitials only, between matches: at most one per 3 finished matches and at least 10 minutes apart (`lib/features/ads/interstitial_policy.dart`). No banners or rewarded ads. `adsRemovedProvider` is the single switch for a future Remove Ads purchase.
- **dev and staging always use Google's official test ids**, hard-coded in `AdConfig.forFlavor`. They cannot be changed at runtime.
- **prod requests no ads** (`AdConfig.forFlavor` returns null and logs why). The native App ID still has to exist or the SDK crashes at launch, so Android `admobAppId` (build.gradle.kts) and iOS `ADMOB_APP_ID` (`ios/Flutter/*-prod.xcconfig`) hold Google's test App ID for now.
- **Prod release blocker:** create the AdMob account and add real ids (app + interstitial unit, Android and iOS): the two native App IDs above plus the unit ids in `AdConfig`.
- Consent uses the UMP flow bundled with google_mobile_ads. Ads load only if `canRequestAds()`. ATT is not implemented.
