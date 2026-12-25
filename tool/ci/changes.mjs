import { execFileSync } from "node:child_process";
import { pathToFileURL } from "node:url";

const jobs = ["flutter", "functions", "website"];

function owners(path) {
  // Both implementations read the same game rules fixtures.
  if (
    path.startsWith("lib/features/game/domain/") ||
    path.startsWith("lib/features/game/data/repositories/") ||
    path.startsWith("test/fixtures/") ||
    path === "test/features/game/data/repositories/rules_parity_test.dart" ||
    path === "functions/src/game_rules.ts" ||
    path === "functions/test/game_rules.test.ts"
  ) {
    return ["flutter", "functions"];
  }
  // The Flutter invite test cross-checks the native projects against both association files.
  if (path.startsWith("website/.well-known/")) return ["flutter", "website"];
  if (path.startsWith("website/") || path === "tool/ci/website.mjs") return ["website"];
  if (path.startsWith("tool/ci/") || path === "tool/check.sh") return jobs;
  if (/^(functions\/|firebase(\.lan)?\.json$|\.firebaserc$|firestore\.rules$)/.test(path))
    return ["functions"];
  if (
    /^(lib|test|android|ios|assets|tool)\//.test(path) ||
    ["pubspec.yaml", "pubspec.lock", "analysis_options.yaml", "l10n.yaml", ".fvmrc", ".metadata"].includes(
      path,
    )
  ) {
    return ["flutter"];
  }
  if (/^(docs|tasks|design)\//.test(path) || /^[^/]+\.md$/.test(path)) return [];
  return jobs;
}

export function checksFor(paths) {
  if (!paths.length) return jobs;
  const selected = new Set(paths.flatMap(owners));
  return jobs.filter((job) => selected.has(job));
}

function changedPaths(base) {
  if (!base || /^0+$/.test(base)) return [];
  try {
    // Compare the actual test tree with the PR base or the previous push tip.
    // A rename must cover both paths, including moves across job boundaries.
    return execFileSync("git", ["diff", "--name-only", "--no-renames", "-z", base, "HEAD", "--"], {
      encoding: "utf8",
    })
      .split("\0")
      .filter(Boolean);
  } catch {
    console.warn("Comparison unavailable. Running all checks.");
    return [];
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const selected = checksFor(changedPaths(process.env.BASE_SHA));
  for (const job of jobs) console.log(job + "=" + selected.includes(job));
}
