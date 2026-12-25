# suuuperXO website

Static HTML, CSS and JavaScript; no frontend build step, application runtime or trackers. Nginx serves the files in the deployment container. The Fredoka font files and their OFL license are in `assets/fonts/`. The confirmed canonical host is `https://suuuperxo.zg0ul.com`. Home and room invitations use distinct, static 1200 × 630 PNGs for Open Graph and large Twitter cards. Neither image contains a room code. Keep the old social-card.png available for policy pages and existing links.

## Social cards

After changing the hero, run `node website/tools/render-social.mjs` from the repository root with Chrome installed (set `CHROME` to the executable path outside macOS). Run `node website/tools/check-social.mjs` to validate both pages and inspect the PNGs in `website/assets/`. Commit the rendered images with the pages. The tools stay outside the public Docker image.

Invite pages deliberately omit a fixed canonical URL and og:url so each shared URL keeps its own room path. Test a fresh link in Instagram after deployment. If it stays in the in-app browser, the page explains how to open an external browser or copy the code. A blocked clipboard selects the code for manual copying. Reset Rush requires 1.1.0 or later, even when the link opens the app successfully.

## Local preview

Run `python3 -m http.server 8000 --directory website` from the repository root, then open `http://localhost:8000/`.

## Deploy with Coolify

Connect the GitHub repository in Coolify and choose the branch containing `website/`. The files must be committed and pushed before Coolify can build them.

| Setting                  | Value                                          |
| ------------------------ | ---------------------------------------------- |
| Build pack / strategy    | Dockerfile                                     |
| Base Directory           | `/website`                                     |
| Dockerfile Location      | `/Dockerfile` (relative to the base directory) |
| Ports Exposes            | `80`                                           |
| Domain                   | `https://suuuperxo.zg0ul.com`                  |
| Health check, if enabled | HTTP `GET /` on port `80`                      |

No environment variables, persistent storage, build command or custom start command are needed. The official Nginx image supplies the start command. Use Coolify's proxy for HTTPS; do not configure TLS inside this container. These paths follow [Coolify's Dockerfile build-context settings](https://coolify.io/docs/applications/builds/dockerfile).

In Cloudflare, point `suuuperxo.zg0ul.com` at the VPS and ensure Coolify can provision its HTTPS certificate. If the Cloudflare proxy is enabled, use [Full (strict) SSL/TLS](https://developers.cloudflare.com/ssl/origin-configuration/ssl-modes/full-strict/) after the origin certificate is valid.

## Invite links

`/join/CODE`, `/staging/join/CODE` and `/dev/join/CODE` all serve `join/index.html`. When the app is installed, the phone opens it instead of this page, because `.well-known/` names the apps allowed to handle those paths. `nginx.conf` holds the routes and serves both `.well-known` files as JSON **without a redirect**, which Apple and Google require.

The Dockerfile explicitly copies only public pages and assets into Nginx's document root. README, Dockerfile, and the Flutter repository are not served. Directory index pages work without an SPA fallback.

After deployment, check `/join/ABCD2345`, `/staging/join/ABCD2345`, `/.well-known/apple-app-site-association` and `/.well-known/assetlinks.json` (200, `application/json`, no redirect). Also check `/`, `/privacy/`, `/delete-account/`, `/robots.txt`, `/sitemap.xml`, and an asset such as `/assets/style.css`. Confirm `/README.md`, `/Dockerfile`, and `/missing-page` return 404. Confirm the published policy pages match the current app and operational practices.

## Local container check

From the repository root, with Docker running:

```sh
docker build -t suuuperxo-website ./website
docker run --rm -p 8080:80 suuuperxo-website
```

Open `http://localhost:8080/`. No Flutter build is involved.

## Policy commitments and game launch checklist

The owner confirmed that `suuuperXO@zg0ul.com` receives requests and will be monitored, the intended audience is ages 13 and older, closed-room live state, invites and command receipts are removed within seven days, and verified deletion requests are completed within 30 days. The policy pages describe these commitments; publishing them does not implement or verify the supporting app and backend processes.

- [ ] Deploy the website and verify its public policy pages, mailbox and HTTPS.
- [ ] Implement and test seven-day cleanup for room state, invites and command receipts.
- [ ] Implement and test deletion of online identity, profile and history, closing active rooms, and removing identifying details from opponents’ results and public rankings where offered. Check provider-held account-linked data, backups and any necessary retention.
- [ ] Establish and test a practical guest identity and minimal verification process for requests. Add a discoverable in-app path to the public deletion request page before store launch.
- [ ] Configure and verify production Firebase, analytics, crash reporting, ads and consent against the policy and store disclosures. Update disclosures as actual integrations and data practices change.
- [x] App Store link (`https://apps.apple.com/app/id6846118685`) checked and added to `index.html` and `join/index.html` (2026-12-24).
- [ ] When Android goes public, add its Play link to both pages and remove the "in testing" text. `assets/join.js` hides the App Store button on Android; show the Play one there instead.
