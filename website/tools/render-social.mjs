// Render the site's own art with Chrome, without a website build step or a running server.
import { execFileSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const root = new URL("../", import.meta.url);
const chrome = process.env.CHROME || "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
const temp = mkdtempSync(join(tmpdir(), "suuuperxo-"));
const home = readFileSync(new URL("index.html", root), "utf8");
const art = home.match(/<div class="hero-art">[\s\S]*?<\/section>/)[0]
  .replace("</section>", "").replaceAll('src="/assets/', 'src="assets/');

try {
  for (const invite of [false, true]) {
    const page = join(temp, "card.html");
    const file = invite ? "invite-card.png" : "game-card.png";
    writeFileSync(page, `<!doctype html><meta charset="utf-8"><base href="${root}">
      <link rel="stylesheet" href="assets/style.css">
      <style>
        body { overflow:hidden; height:630px; position:relative; font-weight:700;
          background:radial-gradient(ellipse at 83% 20%,#413169,transparent 52%),
            radial-gradient(ellipse at 42% 115%,#154663,transparent 65%),#191b3b }
        .invite { background:radial-gradient(ellipse at 50% 92%,#51428f,transparent 70%),#191b3b }
        .copy { position:absolute; top:112px; left:68px; letter-spacing:-3px }
        .brand { font-size:68px; line-height:1; margin-bottom:42px }
        .headline { font-size:102px; line-height:.99; letter-spacing:-4px; text-shadow:0 8px var(--ink) }
        strong { color:var(--yellow); font-weight:700 }
        .hero-art { position:absolute; width:395px; top:117px; right:112px; transform:rotate(6deg) }
        .hero-art .art-caption { display:none }
        .hero-art .exo,.hero-art .ola { width:55% }
        .hero-art .exo {left:-28%;bottom:-23%}
        .hero-art .ola {right:-23%;top:-23%}
        .invite .copy { top:106px; left:0; width:100%; text-align:center }
        .invite .headline {font-size:110px}
        .invite .hero-art {inset:0;width:100%;transform:none}
        .invite .big-board {display:none}
        .invite .exo,.invite .ola {width:344px;top:168px}
        .invite .exo {left:15px;transform:rotate(-12deg)}
        .invite .ola {right:12px;transform:rotate(8deg)}
        .star {position:absolute;color:var(--yellow);font:68px sans-serif}
        .a {top:44px;left:55%}.b {bottom:40px;right:7%;color:var(--teal)}
        .invite .a {left:17%;top:18%}.invite .b {right:18%;bottom:14%}
      </style>
      <body class="${invite ? "invite" : "game"}">
      <div class="star a">✦</div><div class="star b">✦</div>
      <div class="copy"><div class="brand">suuuper<span class="teal-text">X</span><span class="pink-text">O</span></div>
      <div class="headline">${invite ? "Join my<br><strong>room!</strong>" : "Ultimate<br><strong>Tic-Tac-Toe</strong>"}</div></div>
      ${art}`);
    execFileSync(chrome, ["--headless", "--disable-gpu", "--hide-scrollbars",
      "--user-data-dir=" + temp, "--window-size=1200,630", "--force-device-scale-factor=1",
      "--virtual-time-budget=2500", "--screenshot=" + fileURLToPath(new URL("assets/" + file, root)),
      pathToFileURL(page).href], { stdio: "ignore" });
  }
} finally {
  rmSync(temp, { recursive: true, force: true });
}
