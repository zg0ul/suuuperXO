# suuuperxo

SuuuperXO is an Ultimate Tic-Tac-Toe game for Flutter.

## Environments

The app has `dev`, `staging` and `prod` flavors, so every `flutter run` and `flutter build` needs `--flavor`. See [docs/environments.md](docs/environments.md) for builds, signing and TestFlight/Play distribution, and [docs/roadmap.md](docs/roadmap.md) for status and backlog.

## Quality checks

Use Flutter 3.50.2 (see `.fvmrc`) and Node.js 22 to match CI. From the repository root, run:

```sh
flutter pub get --enforce-lockfile
flutter gen-l10n
dart run tool/check_ui.dart
flutter analyze --no-pub --fatal-infos
flutter test --no-pub
npm --prefix functions ci
npm --prefix functions run lint
npm --prefix functions test
```

GitHub Actions runs these checks for pull requests and pushes to `main`.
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
