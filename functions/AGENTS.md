# Cloud Functions: instructions for coding agents

TypeScript on Node 22, Functions v2, region `europe-west1`. The root `AGENTS.md` also applies.

| File | Owns |
|---|---|
| `src/index.ts` | Callable endpoints: check sign-in, pull fields out, delegate. No logic |
| `src/rooms.ts` | Room lifecycle: create, preview, join, start, server clock. `RoomRecord` type |
| `src/matches.ts` | Moves, resign, rematch, leave, timeouts, expiry and purging closed rooms |
| `src/game_rules.ts` | Pure rules, no Firebase (lint-enforced). Mirrors the Dart rules |
| `src/deadlines.ts` | Speed-turn timers and the one-minute sweep of due rooms |
| `src/accounts.ts` | Deleting a player's online data and identity |
| `src/billing.ts` | Spending cap |

## Every state-changing command

1. Treats all input as `unknown` and validates it.
2. Checks that the caller is a member of the room, or may become one.
3. Runs in one Firestore transaction, with reads before writes.
4. Stores a receipt under the command ID, so a retry returns the first answer instead of acting twice.
5. Increments `revision`; match changes also increment `match.version`.
6. Uses server time. Never trust a client clock.

Throwing inside a transaction rolls back every write in it. Never write and then throw.

Errors are `HttpsError` with a `snake_case` reason. The app maps these in `RoomError.from` (`lib/features/rooms/application/room_controller.dart`), so add new reasons there too.

## Checks

```sh
npm run lint && npm test     # pure tests
npm run test:emulator        # needs emulators; full command in the root README
```

Changes to `rooms.ts`, `matches.ts`, `deadlines.ts` or `firestore.rules` need an emulator test. Never deploy unless asked.
