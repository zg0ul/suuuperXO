# Review rules for suuuperXO

For code review (`/code-review` and any reviewer agent). The project rules are in `AGENTS.md`.

- **Important** means a player or the owner gets hurt: a broken or unfair match, lost progress or purchases, a client writing game state, offline play waiting on the network, an ad or telemetry call breaking a match, prod falling back to dev data, or storage that contradicts the privacy page. These invariants come from `AGENTS.md`.
- Every claim about behaviour needs a `file:line` and a concrete scenario. If you can't name one, drop the finding.
- When a defect follows a pattern, say where else it appears so every case gets fixed together.
- A game-rule change that edits only one of `game_repository.dart` and `functions/src/game_rules.ts`, or adds no fixture case, is Important.
- Skip lockfiles, generated files (`*.g.dart`, `*.freezed.dart`, `lib/l10n/generated/`) and anything `tool/check.sh` already enforces.
- Style and naming are Nits. Report five at most.
