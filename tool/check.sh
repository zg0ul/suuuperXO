#!/usr/bin/env bash
# Run the local checks for all parts of the project. Usage: tool/check.sh [--fix]
set -euo pipefail
cd "$(dirname "$0")/.."

# Prefer the pinned SDK (.fvmrc) when FVM has linked it.
if [ -d .fvm/flutter_sdk/bin ]; then export PATH="$PWD/.fvm/flutter_sdk/bin:$PATH"; fi

sources=()
while IFS= read -r file; do
  if [ -f "$file" ]; then sources+=("$file"); fi
done < <(git ls-files --cached --others --exclude-standard '*.dart' | grep -vE '\.(g|freezed)\.dart$')

if [ "${1:-}" = "--fix" ]; then
  dart fix --apply
  dart format "${sources[@]}"
fi

step() { printf '\n▸ %s\n' "$1"; }

if [ "${SKIP_WEBSITE:-}" != 1 ]; then
  step 'CI routing and website'
  node --test tool/ci/changes.test.mjs
  node tool/ci/website.mjs
fi

step 'Packages and translations'
flutter pub get --enforce-lockfile
flutter gen-l10n
step 'Formatting'
dart format --output=none --set-exit-if-changed "${sources[@]}"
step 'Architecture boundaries'
dart run tool/check_architecture.dart
step 'UI conventions'
dart run tool/check_ui.dart
step 'Analyzer and lints'
flutter analyze --no-pub --fatal-infos

# The Claude Code Stop hook sets this; the test suite takes minutes, so it stays in the full run and CI.
if [ "${CLAUDE_STOP_CHECK:-}" = 1 ]; then printf '\nFast checks passed. Tests still need the full tool/check.sh.\n'; exit 0; fi

step 'Flutter tests'
flutter test --no-pub

if [ "${SKIP_FUNCTIONS:-}" != 1 ]; then
  step 'Functions'
  [ -d functions/node_modules ] || npm --prefix functions ci
  npm --prefix functions run lint
  npm --prefix functions test
fi

printf '\nAll checks passed.\n'
