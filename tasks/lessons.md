# Engineering lessons

## Browser workflow (2026-12-11)

- When the owner asks to use their computer for Play Console, use Computer Use in their existing browser session. Do not substitute the embedded preview browser; it may use a different Google account.
- For a blank browser module, inspect visible console errors before repeating reloads or asking the owner to do so. `ERR_BLOCKED_BY_CLIENT` on AdMob consent scripts was caused by uBlock Origin Lite. Obtain approval for a site-only exception, then restore the original filtering when finished.
- Do not infer that AI-assisted vector/code work requires an AI-generated-media declaration merely because an assistant helped produce it. Check the exact scope of the declaration and follow the owner's direction. For this Play listing, the owner explicitly instructed that no assets be labeled AI-generated; verify and remove any already-applied labels before continuing.

## Store declarations and release scope

- Base store guidance and website policy drafts on the intended submission scope the user describes, not only today's implementation. Distinguish launch features from later plans, and confirm unknown practices rather than inventing them.
- When planning this cross-platform app's production launch, include both Apple and Google production app records and platform configuration, even if the latest console work was Android-only. Share the production backend; distinguish store-specific signing, privacy forms, AdMob IDs and tester invitations.
- Use `suuuperXO` for the public app name and Apple identifier description. Do not append `Production`; environment routing belongs in configuration, while the existing staging record keeps its explicit staging label.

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

## Translations (2026-12-13)
- Arabic marks gender on verbs and adjectives, and the first translation made Ola masculine. Ola is female and Exo is male. A `{name}` can be either mascot or a friend of any gender, so word those lines neutrally; Ola's own lines are feminine. Tell a translator this up front.
- Right to left mirrors rows but not `Positioned(left:/right:)`. Home's bubble stayed on the right while Ola moved left. Place anything tied to a mirrored widget with `PositionedDirectional`, and look at every new language on a device.

## Build-in-public storytelling (2026-12-13)
- For a series starting at the beginning, match each post to the actual visual stage of the build. Save polished footage for later reveals and distinguish retrospective milestones from live updates.
- Name established games up front. For suuuperXO, credit Ultimate Tic-Tac-Toe as the game and focus the story on the developer’s own design and implementation.

## Platform plugins (2026-12-14)
- The first staging build with sound was silent on the owner's iPhone. `audioplayers` builds the iOS audio session only when the platform is iOS, and iOS refuses `mixWithOthers` with the `ambient` category; the catch-all that keeps a match safe then turned sound off for the session, so nothing showed. Widget tests run as Android and use a silent player, so they never built it. Test platform-specific plugin setup under `debugDefaultTargetPlatformOverride` for each platform (`sound_effects_test.dart` does now), and try anything audible on a real phone before calling it done.
