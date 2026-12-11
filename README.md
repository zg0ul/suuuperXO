# suuuperxo

SuuuperXO is an Ultimate Tic-Tac-Toe game for Flutter.

## Start here

- [docs/how-it-works.html](docs/how-it-works.html): illustrated guide to the game, app and server. Open it in a browser.
- [docs/architecture.md](docs/architecture.md): structure, data flow, import rules and decisions.
- [docs/roadmap.md](docs/roadmap.md): status and backlog.
- [AGENTS.md](AGENTS.md): rules for coding agents, also a good summary for people.

## Environments

The app has `dev`, `staging` and `prod` flavors, so every `flutter run` and `flutter build` needs `--flavor`. See [docs/environments.md](docs/environments.md) for builds, signing and TestFlight/Play distribution, and [docs/roadmap.md](docs/roadmap.md) for status and backlog.

## Quality checks

Use Flutter 3.50.2 (see `.fvmrc`) and Node.js 22 to match CI. From the repository root, run:

```sh
tool/check.sh          # formatting, architecture, UI conventions, analyzer, tests, functions
tool/check.sh --fix    # apply lint fixes and formatting first
```

GitHub Actions runs the same script, plus the emulator tests below, for pull requests and pushes to `main`, `staging` and `dev`.
The Dart and TypeScript rules suites share fixtures in `test/fixtures/`.

## Flutter UI conventions

- Keep one concrete widget per Dart file. A widget may keep its state class and private painter nearby. Dart parts preserve private widgets within their feature library.
- Add visible copy to `lib/l10n/app_en.arb` and read it via `context.l10n`. Use placeholders and plurals for dynamic messages. Keep stable values such as difficulty and theme IDs independent of translations.
- Use `AppTypography` for type sizes and tracking and `AppSpacing` for insets and gaps. Derive board dimensions from layout constraints.
- The UI check flags extra widget declarations, literal copy, and literal type sizes and spacing in UI code. Layout calculations, navigation paths, and widget keys use their own values.

Run the private room integration tests locally with Java 21 or newer:

```sh
npm --prefix functions run build
npm exec --yes --package=firebase-tools@15.38.1 -- firebase emulators:exec \
  --project demo-suuuperxo --only auth,firestore,functions \
  'npm --prefix functions run test:emulator'
```

For a local two-device match, start those emulators with `firebase emulators:start` using the same demo project. Build each app with `--flavor dev --dart-define=FIREBASE_EMULATOR_HOST=<reachable-host>`. Use `127.0.0.1` from the iOS Simulator and `10.0.2.2` from the Android Emulator when the backend runs on the same machine. Use separate guest sessions and open **Play Together** on both devices.
