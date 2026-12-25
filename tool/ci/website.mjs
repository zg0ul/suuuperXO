// Run with Node 22 and Chrome. Serve the public files only, without changing the site.
import "../../website/tools/check-social.mjs";
import assert from "node:assert/strict";
import { execFile } from "node:child_process";
import { mkdtempSync, readdirSync, readFileSync, rmSync } from "node:fs";
import { createServer } from "node:http";
import { tmpdir } from "node:os";
import { extname, join } from "node:path";
import { promisify } from "node:util";

const pages = [
  "/",
  "/privacy/",
  "/delete-account/",
  "/join/abcd2345",
  "/dev/join/ABCD2345",
  "/staging/join/ABCD2345",
  "/join/short",
];

// Runs inside Chrome after all frames load. Frames give us exact viewport widths
// even when the browser enforces a minimum window size.
function inspect(assets) {
  const errors = [];
  const frames = [...document.querySelectorAll("iframe")];
  for (const frame of frames) {
    const doc = frame.contentDocument;
    const path = doc.location.pathname;
    const check = (ok, reason) => {
      if (!ok) errors.push(`${path} at ${frame.width}px: ${reason}`);
    };
    const visible = (selector) =>
      [...doc.querySelectorAll(selector)].some((el) => el.getClientRects().length);
    check(visible("main h1"), "missing heading");
    check(doc.documentElement.scrollWidth <= Number(frame.width), "horizontal overflow");
    for (const image of doc.images) check(image.naturalWidth, image.src);

    for (const element of doc.querySelectorAll("link[href], [src]")) {
      const url = new URL(element.src || element.href);
      if (url.pathname.startsWith("/assets/"))
        check(assets.includes(url.pathname), "missing " + url.pathname);
    }

    for (const link of doc.links) {
      if (![location.origin, "https://suuuperxo.zg0ul.com"].includes(link.origin)) continue;
      const target = frames.find((other) => other.contentDocument.location.pathname === link.pathname);
      check(
        target &&
          (!link.hash || target.contentDocument.getElementById(decodeURIComponent(link.hash.slice(1)))),
        "broken link " + link.href,
      );
    }

    const store = [...doc.links].filter((link) => /App Store/.test(link.textContent));
    if (path === "/" || path.includes("/join/")) {
      check(store.length === (path === "/" ? 2 : 1), "missing App Store link");
      for (const link of store) {
        check(link.href === "https://apps.apple.com/app/id6846118685", "wrong App Store target " + link.href);
      }
    }
    if (path.includes("/join/")) {
      const valid = path !== "/join/short";
      const test = !path.startsWith("/join/");
      check(visible("#invite") === valid && visible("#broken") !== valid, "wrong invite state");
      check(visible("#store") === (valid && !test), "wrong store visibility");
      if (valid) check(doc.querySelector("#code")?.innerText === "ABCD2345", "wrong room code");
      if (test) check(visible("#get-test"), "missing test app instructions");
    }
  }
  document.body.textContent = errors.join("\n") || "PASS";
}

const assets = readdirSync(new URL("../../website/assets/", import.meta.url), { recursive: true }).map(
  (file) => "/assets/" + file,
);
const frames = pages.flatMap((path) =>
  [375, 1440].map((width) => `<iframe width="${width}" height="900" src="${path}"></iframe>`),
);
const harness = `<!doctype html><link rel="icon" href="data:,">${frames.join("")}
  <script>addEventListener("load", () => (${inspect})(${JSON.stringify(assets)}))</script>`;
const types = {
  ".html": "text/html",
  ".css": "text/css",
  ".js": "text/javascript",
  ".svg": "image/svg+xml",
  ".webp": "image/webp",
  ".ttf": "font/ttf",
  ".png": "image/png",
};
const missing = new Set();
const server = createServer((req, res) => {
  const path = new URL(req.url, "http://localhost").pathname;
  res.setHeader("Content-Security-Policy", "default-src 'self' data: 'unsafe-inline'");
  if (path === "/smoke") return res.writeHead(200, { "Content-Type": "text/html" }).end(harness);
  try {
    const file = pages.includes(path)
      ? path.includes("/join/")
        ? "/join/index.html"
        : path + "index.html"
      : path;
    if (!assets.includes(file) && !pages.includes(path)) throw Error("Unknown path");
    const data = readFileSync(new URL("../../website" + file, import.meta.url));
    res.writeHead(200, { "Content-Type": types[extname(file)] || "application/octet-stream" }).end(data);
  } catch {
    missing.add(path);
    res.writeHead(404).end();
  }
});

const chrome =
  process.env.CHROME ||
  (process.platform === "darwin"
    ? "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
    : "google-chrome");
const profile = mkdtempSync(join(tmpdir(), "website-"));
try {
  await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
  const { stdout } = await promisify(execFile)(
    chrome,
    [
      "--headless",
      "--disable-background-networking",
      "--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE 127.0.0.1",
      "--user-data-dir=" + profile,
      "--dump-dom",
      `http://127.0.0.1:${server.address().port}/smoke`,
    ],
    { timeout: 30000 },
  );
  assert.equal(missing.size, 0, "Missing website files: " + [...missing].join(", "));
  assert.equal(stdout.match(/<body>([\s\S]*)<\/body>/)?.[1], "PASS");
  console.log("Website checks passed at 375px and 1440px");
} finally {
  server.close();
  rmSync(profile, { recursive: true, force: true });
}
