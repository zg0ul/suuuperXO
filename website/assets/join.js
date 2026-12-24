// Reads the room code from /join/CODE, /staging/join/CODE or /dev/join/CODE.
const invite = location.pathname.match(/^\/(?:(dev|staging)\/)?join\/([0-9A-HJKMNP-TV-Z]{8})\/?$/i);

if (invite) {
  const [, flavor, rawCode] = invite;
  const code = rawCode.toUpperCase();
  document.getElementById("code").textContent = code;
  document.getElementById("invite").hidden = false;
  document.getElementById("broken").hidden = true;

  // Test invites only open in their own test app, so the App Store version would be the wrong one to install.
  document.getElementById("get").hidden = Boolean(flavor);
  document.getElementById("get-test").hidden = !flavor;

  const copy = document.getElementById("copy");
  copy.addEventListener("click", async () => {
    try {
      await navigator.clipboard.writeText(code);
      copy.textContent = "Copied!";
    } catch {
      // Clipboard access can be blocked inside chat apps; the code is selectable.
      getSelection().selectAllChildren(document.getElementById("code"));
    }
  });

  // Chat apps on Android may open links in their own browser; this hands the same link to the app.
  if (/android/i.test(navigator.userAgent)) {
    const open = document.getElementById("open");
    const app = "com.zg0ul.suuuperxo" + (flavor ? "." + flavor.toLowerCase() : "");
    const here = encodeURIComponent(location.href + "#no-app");
    open.href = `intent://${location.host}${location.pathname}#Intent;scheme=https;package=${app};S.browser_fallback_url=${here};end`;
    open.hidden = false;
    document.getElementById("store").hidden = true;
  }
}
