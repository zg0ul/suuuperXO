# AI Arena: feasibility and plan

Status: ⬜ proposed. Nothing here is built. This is the plan for bot *personalities* on top of the existing engine, with no LLM.

## Idea

Today's bot has four strengths (Easy, Medium, Hard, Impossible) that differ only in search effort and randomness. AI Arena adds named opponents with a recognisable **style**, so playing the bot feels like meeting a character rather than turning a dial:

| Persona | Feel | Strength band |
|---|---|---|
| Beginner | Makes natural mistakes, never blunders an instant win (already true for every level). | ≈ Easy |
| Aggressive | Chases captures, sends you to boards it wants, takes risks. | ≈ Medium |
| Defensive | Blocks first, avoids sending you to boards you can capture, plays for draws when behind. | ≈ Medium–Hard |
| Tactical | Sets up double threats, punishes free moves. | ≈ Hard |
| Master | The strongest search we can afford on a phone. | ≥ Impossible |

## Why it's feasible with the current engine

`lib/features/game/domain/bot/bot_engine.dart` is MCTS with uniform random playouts on a compact `Position`, run on an isolate. Personas need three cheap levers, all inside pure Dart:

1. **Biased playouts** (the "ponytail" note in `_mcts`). Replace the uniform playout move with a weighted pick: weight captures, blocks, and "don't send to a board the opponent can take". Each persona is a weight vector. This also makes every persona *stronger per iteration*, which matters for Reset Rush, whose random playouts are about 2.5× longer than Classic's.
2. **Root move preference.** After search, choose among root moves within ε of the best visit count using persona taste (Aggressive prefers capture moves, Defensive prefers moves that keep the opponent routed to closed boards). Taste never overrides a clearly better move, so personas stay sound.
3. **Effort and noise.** Iterations, time budget and randomness, exactly as difficulty works today.

No new dependency, no network, works offline and in Reset Rush (the `Position` already plays both variants).

## Risks

- **Personas that feel the same.** Style must show in the first few moves. Validate with bot-vs-bot statistics: captures per game, blocks per game, average routing to closed boards. If two personas' numbers overlap, merge them.
- **Strength inversions.** Biased playouts can make a "style" bot beat a "stronger" one. Gate every change with a round-robin (the scratch arena used for Reset Rush tuning does this: N games per pairing, alternating first player, per variant).
- **Phone budget.** Master must stay under ~1.5 s per move on a mid-range Android. Measure on device, not desktop.
- **Determinism for tests:** keep `random:` injectable, as today.

## Plan (each step shippable alone)

1. Playout policy hook: `_mcts(..., playout: PlayoutPolicy)`; default stays uniform so Classic difficulties don't change until we choose to. Tests: legal moves only, deterministic with a seed.
2. Round-robin harness in `test/` (tagged slow, off CI) that prints a table per variant.
3. Personas as data: `BotPersona {id, playoutWeights, rootTaste, iterations, budget, randomness}`; existing difficulties become four personas, so nothing else in the app changes.
4. UI: an Arena screen with persona cards (character, one-line style, best result vs that persona). Uses the cosmetics character renderer; persona characters are cosmetic only.
5. Progression hook: "beat every persona" achievements; first win vs each persona gives XP once (ledger event `arena:<persona>`).
6. Analytics: `bot` param on match events becomes the persona id (difficulty kept for continuity).

## Out of scope

LLM opponents, server-side bots, online bot matchmaking, rating per persona.
