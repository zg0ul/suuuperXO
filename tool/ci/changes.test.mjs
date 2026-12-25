import assert from "node:assert/strict";
import { test } from "node:test";
import { checksFor } from "./changes.mjs";

const all = ["flutter", "functions", "website"];
const both = ["flutter", "functions"];

for (const [paths, expected] of [
  [["website/index.html", "website/assets/site.js"], ["website"]],
  [["website/.well-known/assetlinks.json"], ["flutter", "website"]],
  [["website/.well-known/apple-app-site-association"], ["flutter", "website"]],
  [["lib/main.dart", "pubspec.lock", "ios/Runner/Info.plist"], ["flutter"]],
  [["functions/src/accounts.ts", "firestore.rules"], ["functions"]],
  [["firebase.json"], ["functions"]],
  [["lib/features/game/data/repositories/game_repository.dart"], both],
  [["lib/features/game/domain/match/game_variant.dart"], both],
  [["functions/src/game_rules.ts"], both],
  [["test/fixtures/game_rules.json"], both],
  [["functions/test/game_rules.test.ts"], both],
  [["test/features/game/data/repositories/rules_parity_test.dart"], both],
  [
    ["lib/main.dart", "website/assets/style.css"],
    ["flutter", "website"],
  ],
  [
    ["functions/src/index.ts", "website/nginx.conf"],
    ["functions", "website"],
  ],
  [["README.md", "docs/architecture.md", "tasks/todo.md"], []],
  [[".github/workflows/quality.yml"], all],
  [["tool/ci/changes.mjs"], all],
  [["tool/ci/website.mjs"], ["website"]],
  [["new-config"], all],
  [[], all],
]) {
  test(paths.join(", ") || "empty comparison fails safe", () => {
    assert.deepEqual(checksFor(paths), expected);
  });
}
