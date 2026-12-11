# Engineering lessons

## Store declarations and release scope

- Base store guidance and website policy drafts on the intended submission scope the user describes, not only today's implementation. Distinguish launch features from later plans, and confirm unknown practices rather than inventing them.

## Flutter UI conventions

- Agree on widget file ownership, localization, and design tokens before adding screens. A clean analyzer run alone does not enforce project-specific UI conventions.
- Keep one concrete widget per Dart file. Its `State` and private painter may live beside it. Put player-facing strings in the generated ARB catalog and use placeholders for dynamic values. Keep typography and spacing on shared tokens.
- Exercise the UI convention checks in CI and verify that they reject violations before relying on them for new work.
- Snapshot untracked source before a scripted refactor. Use Dart’s syntax tree to move declarations and validate every output before writing it.

## Git hygiene

- With uncommitted work belonging to someone else in the tree, never use `git commit -a`. Commit with explicit paths (`git commit -- <paths>`) and check `git show --stat HEAD` afterwards.

## simpilot tokens (2026-12-08, repeated twice)
- Never pipe `simpilot acquire` through `tail`/`head`: the `SIMPILOT_TOKEN=` line scrolls off and the lease can't be released. Capture to a file (`simpilot acquire ... > $SCRATCH/lease.env`) and `grep TOKEN` it.

## Visual direction
- "Match the colour to the letter" had two opposite readings, and the wrong one was built. When a visual request can be read two ways, show a mock-up of the intended result and get a yes before writing code.

## Riverpod
- Riverpod 3 retries a failing provider by itself, so the screen keeps showing a spinner. For anything a person waits on, set `retry: (_, _) => null` and offer a "Try again" button.

## Android release builds
- Debug builds skip code shrinking. A release build once crashed at launch while every test passed. Install and open the release build before uploading it.
