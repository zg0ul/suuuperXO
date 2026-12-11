# SuuuperXO Invites, Commerce and Release Implementation Plan

> **For agentic workers:** Use superpowers:subagent-driven-development for execution. The [launch plan](2026-12-05-suuuperxo-launch.md) defines global constraints, dispatch, review focus and verification. Read your numbered task and the interfaces it consumes.

**Goal:** Finish invite delivery, guest privacy and optional purchases, then prove the launch build on iOS and Android.

**Architecture:** HTTPS invitation URLs lead to the same join path as a room code. A purchase adapter obtains store products and verified entitlements. Match result navigation calls an independent ads policy that can fail open for gameplay and closed for ad delivery.

**Tech stack:** Flutter, GoRouter, HTTPS link association, Firebase Hosting and Functions, RevenueCat (proposed), Google Mobile Ads and UMP, platform sandbox/store tooling.

**Spec:** [SuuuperXO launch design](../specs/2026-12-05-suuuperxo-launch-design.md).

## Ownership and execution inputs

- Use the Task 1 room code format and Task 5 join path. The orchestrator edits GoRouter, `main.dart`, `pubspec.*`, and final signing and deployment configuration. Tasks 9 and 10 can build public pages as separate files before the deployed host is known. Their integration needs the room milestone.
- The proposed billing adapter is RevenueCat with anonymous store-backed identity. This keeps store verification and acknowledgement in a managed service and keeps purchases independent of the Firebase guest room identity. All purchase products are non-consumable. Confirm provider terms, pricing and dashboard access before onboarding it. Run the Flutter store surface against a fake until then.
- A test domain and signed test app are required to prove native link association. Store accounts, sandbox SKUs and devices are required to prove store behavior. They do not gate parser, fake adapter, ad policy or local match work.

### Task 9: Invite links and install fallback

**Files:** Create `lib/features/rooms/domain/room_invite.dart`, `hosting/join/index.html`, and parser/router tests under `test/features/rooms/`. Modify `firebase.json`, Android's `android/app/src/main/AndroidManifest.xml`, and iOS's Runner entitlements/project. Orchestrator integrates `/join/:code` in `lib/app/router.dart`. Produce association files in `hosting/.well-known/` from the approved domain, team ID and Android signing fingerprints.

- [ ] Test `Uri buildInviteUri(Uri origin, String code)` and `String? parseInviteCode(Uri uri, Set<String> allowedHosts)`. Require HTTPS, an exact allowed host and the join path with a valid code. Verify a cold invite and a warm invite reach the lobby preview and never bypass confirmation. Verify malformed or expired invites allow manual entry. Load the fallback with fake store URLs and confirm the code can be copied safely, including when clipboard access fails.
- [ ] Add the share action with the OS share sheet and code copy. Serve the invite landing page for `/join/**`. Configure test-domain Universal Links and App Links; iOS uses the Team ID and bundle ID, Android uses the application ID and app-signing certificate fingerprint. The fallback shows store links and the code for manual entry after install. Keep codes out of analytics and avoid third-party scripts on the invite page.
- [ ] Run `flutter test test/features/rooms`, then test cold and warm links and the uninstalled fallback with a test domain and both platforms. Repeat with store-distributed signing before release. [Flutter link setup](https://docs.flutter.dev/cookbook/navigation)

### Task 10: Guest deletion and room cleanup

**Files:** Add `functions/src/guest_privacy.ts`, `functions/test/guest_privacy.emulator.test.ts`, `hosting/delete-account/index.html`, and `test/features/settings/guest_privacy_test.dart`. Modify the room lifecycle worker and `lib/features/settings/presentation/screens/settings_screen.dart` through the Task 7 owner before adding Restore Purchases in Task 11.

- [ ] Test that only the guest owner can initiate deletion, active rooms close and the other player sees a clear result, owner result summaries are removed, retained opponent history contains no deleted identity, and retries can finish a partial deletion. Time-travel seven days after room closure and check cleanup of room state, invites and receipts. Test that the public deletion path has a usable submission route for a player who uninstalled the app.
- [ ] Implement `deleteGuestData()` through a trusted callable and an idempotent server cleanup. Revoke the auth session after eligibility to resume cleanup is persisted. Clear the app's cached online session and room state. Offer an owner-verifiable web request path with the app name and data-deletion details. For guest-only accounts, use an opaque request reference the user can save while signed in and a public support route for requests without it. Validate the actual guest deletion experience against both stores during beta. Keep receipt/entitlement data required for store restore separate from gameplay identity.
- [ ] Run the Task 2 emulator command and `flutter test test/features/settings`. Open the public path without the app and exercise a real request through the test workflow. [Apple account deletion](https://developer.apple.com/go/?id=ar-ad-support) · [Google Play account deletion](https://support.google.com/googleplay/android-developer/answer/13327111)

### Task 11: Store catalog and verified entitlements

**Files:** Create `lib/features/shop/domain/purchase_service.dart`, `lib/features/shop/data/revenuecat_purchase_service.dart`, `lib/features/shop/presentation/providers/purchases_provider.dart`, and `test/features/shop/`. Replace placeholder currency and ownership in `lib/features/shop/presentation/screens/shop_screen.dart`. Add Restore Purchases in Settings after Task 10's screen changes.

- [ ] Define `PurchaseService.loadProducts()`, `purchase(productId)`, `restore()`, and `watchEntitlements()`. Test product-localized prices, unavailable catalog, cancelled/pending/interrupted transactions, verified activation, invalid verification, duplicate updates, confirmed revocation, and restore after reinstall. For Remove Ads, use `unknown`, `owned`, and `unowned`. Pending and unresolved restore must keep ads suppressed. Verified ownership stays available offline, and the UI never grants a new purchase based on an unverified local flag.
- [ ] Implement the fake-backed store and adapter. Launch with `remove_ads` plus a small set of theme entitlements, mapping across approved platform SKU IDs in config. Process the managed SDK's verified updates and refresh on resume, restore and purchase completion. Make theme application and persistence idempotent and fall back to a free theme after revocation. Keep gameplay available if purchases fail or the store is unavailable.
- [ ] Run `flutter test test/features/shop`. With sandbox product setup, exercise each status on Apple and Google, record what each sandbox actually produces, and verify the configured non-consumables restore under the same store account. [RevenueCat Flutter setup](https://www.revenuecat.com/docs/getting-started/installation/flutter) · [Trusted Entitlements](https://www.revenuecat.com/docs/customers/trusted-entitlements) · [Purchase restore](https://www.revenuecat.com/docs/getting-started/restoring-purchases)

### Task 12: Consent and ad breaks

**Files:** Create `lib/features/ads/domain/ad_policy.dart`, `lib/features/ads/data/google_mobile_ads_service.dart` and `test/features/ads/`. Integrate at the result-to-Home action in local and online screens after Tasks 7–8 and 11. Orchestrator supplies app-level test IDs, production configuration and a remotely controlled ad-enable flag.

- [ ] Test `canShowInterstitial(AdContext context)` with a fake clock, consent service, entitlement stream and ad service. Assert first match, pending purchase, ownership, unknown entitlement, absent consent, no ad, disabled config and rematch do not produce a show. After the first result, assert a show only on results-to-Home after at least three eligible unique match completions and at least ten minutes since the prior show. Confirm repeated result events do not increment the count. Treat board wins and draws as eligible and allow exit immediately if an ad is unavailable or fails.
- [ ] Integrate UMP and a Settings privacy entry when required. Only request ads after the SDK reports ad requests are allowed. Load with test ads in development. Persist the count and timestamp, update them after a successful show, and recheck entitlement and current navigation immediately before showing. Fetch an independent ad-enable config and default to disabled if it cannot be confirmed. Do not route a player through an ad when they accept or wait for a rematch.
- [ ] Run `flutter test test/features/ads` and verify test ad/consent flows on both platforms, including declined or unavailable consent, enable flag changes, and late ad-load events after leaving results. [AdMob interstitials](https://developers.google.com/admob/flutter/interstitial) · [Flutter UMP setup](https://developers.google.com/admob/flutter/privacy)

### Task 13: Beta, release evidence and store readiness

**Files:** Orchestrator owns release settings in `android/app/build.gradle.kts`, `ios/Runner.xcodeproj/project.pbxproj`, `ios/Podfile`, platform entitlements and `firebase.json`. Record builds, configuration requirements, beta scenarios and results in `docs/release/suuuperxo-release.md` as the checks run.

- [ ] Verify IDs and signing before registering or distributing. The current Android release uses debug signing. Configure production credentials and verify the Android fingerprint used for links matches the distributed app. Set up an explicit dev versus production configuration for Firebase, commerce, and ads. Supply approved audience/regions, privacy and support pages, deletion path, store assets, and moderator/review instructions for playing together. Keep credentials outside Git.
- [ ] Run `flutter analyze --no-pub`, `flutter test --no-pub`, Functions build, unit and emulator suites, `flutter build appbundle --release` and `flutter build ipa --release` with the intended signing/configuration. On approved signed beta distributions verify cold/warm/install invites, local startup without network, cross-platform rooms and reconnect, expiry and timed tasks, accessibility and frame behavior, sandbox purchase/restore and test ads. Check that no test SKU, sample balance, or placeholder mode is exposed in a production build.
- [ ] Observe four pairs trying the invite, match and rematch sequence. Compare installed-app invite-to-lobby time against the 30-second target. Record time to first shared move, where players need help, and invite/join/rematch failure causes. Fix launch-blocking failures and repeat those scenarios. Record versions, devices and verified outcomes, plus everything that requires a later external action. Deploy to production and submit only after the release decision.
