// Run from any directory with Node. Chat crawlers need metadata before any JavaScript runs.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const images = new Set();
for (const path of ["index.html", "join/index.html"]) {
  const html = readFileSync(new URL("../" + path, import.meta.url), "utf8");
  const tags = new Map([...html.matchAll(/<meta\s+(?:name|property)="([^"]+)"\s+content="([^"]+)"/g)]
    .map(([, key, value]) => [key, value]));
  const image = new URL(tags.get("og:image"));
  assert.equal(image.origin, "https://suuuperxo.zg0ul.com");
  const data = readFileSync(new URL(".." + image.pathname, import.meta.url));
  assert.equal(data.toString("ascii", 1, 4), "PNG");
  assert.ok(data.length < 1024 * 1024, path);
  for (const [name, offset, size] of [["width", 16, 1200], ["height", 20, 630]]) {
    assert.equal(data.readUInt32BE(offset), size);
    assert.equal(tags.get("og:image:" + name), String(size));
  }
  assert.equal(tags.get("twitter:card"), "summary_large_image");
  for (const key of ["title", "description", "image", "image:alt"]) {
    assert.ok(tags.get("og:" + key), path + " lacks " + key);
    assert.equal(tags.get("twitter:" + key), tags.get("og:" + key));
  }
  images.add(image.href);
}
assert.equal(images.size, 2, "Room invites need a dedicated share image");
