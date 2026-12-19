---
name: verify
description: Run suuuperXO and exercise a change the way a player would, before calling a behaviour change done. Use after any change to screens, game logic, navigation, online play, ads or settings, and whenever the owner reports "that didn't work".
---

# Verify a change in the running app

Passing checks prove the code compiles and the tests pass. They don't prove a match plays. For every behaviour change, run the app, go through the part that changed, try one thing that should fail, and show the evidence.

## 1. Get a device

- **iOS:** load the `simpilot` skill and lease a simulator (`--task minimal` for UI, `full` when unsure). Open it with the T3 device tools using that UDID.
- **Android:** use the emulator through the T3 device tools.

## 2. Run the dev flavor

```sh
flutter run --flavor dev -d <device id>          # against the suuuperxo-dev Firebase project
```

`--flavor` is always required; plain `flutter run` fails on purpose. For online play without touching the dev project, start the emulators and pass the host (see README "local two-device match"):

```sh
flutter run --flavor dev -d <device id> --dart-define=FIREBASE_EMULATOR_HOST=127.0.0.1   # Android emulator: 10.0.2.2
```

Release-only problems (code shrinking, real ad units) don't show in debug. If the change touches ProGuard rules, ads or startup, also launch a release build as `docs/environments.md` describes.

## 3. Exercise the change

- **Offline play** is the quickest path to a real match and must work with no network: try airplane mode if the change could touch startup or Firebase.
- Go through the exact screen or rule you changed, then **one failure case**: an illegal move, a lost connection, a long translated string (Arabic too), a cancelled purchase.
- Game-rule changes: the rule exists in Dart and in `functions/src/game_rules.ts`. Check both agree on the case you changed (the shared fixture is `test/fixtures/game_rules.json`).

## 4. Report

Say what you ran, on which device and flavor, what you did, and what you saw: attach a screenshot from the device tools for UI changes. Say plainly what you couldn't verify (for example iOS when only Android was available). Release the SimPilot lease when done.
