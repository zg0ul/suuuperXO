# suuuperXO website

Static HTML, CSS and JavaScript; no frontend build step, application runtime or trackers. Nginx serves the files in the deployment container. The Fredoka font files and their OFL license are in `assets/fonts/`. The confirmed canonical host is `https://suuuperxo.zg0ul.com`. The social sharing image in `assets/social-card.png` is rendered from the landing page header and hero using the same game branding. Regenerate it if that design changes.

## Local preview

Run `python3 -m http.server 8000 --directory website` from the repository root, then open `http://localhost:8000/`.

## Deploy with Coolify

Connect the GitHub repository in Coolify and choose the branch containing `website/`. The files must be committed and pushed before Coolify can build them.

| Setting | Value |
| --- | --- |
| Build pack / strategy | Dockerfile |
| Base Directory | `/website` |
| Dockerfile Location | `/Dockerfile` (relative to the base directory) |
| Ports Exposes | `80` |
| Domain | `https://suuuperxo.zg0ul.com` |
| Health check, if enabled | HTTP `GET /` on port `80` |

No environment variables, persistent storage, build command or custom start command are needed. The official Nginx image supplies the start command. Use Coolify's proxy for HTTPS; do not configure TLS inside this container. These paths follow [Coolify's Dockerfile build-context settings](https://coolify.io/docs/applications/builds/dockerfile).

In Cloudflare, point `suuuperxo.zg0ul.com` at the VPS and ensure Coolify can provision its HTTPS certificate. If the Cloudflare proxy is enabled, use [Full (strict) SSL/TLS](https://developers.cloudflare.com/ssl/origin-configuration/ssl-modes/full-strict/) after the origin certificate is valid.

The Dockerfile explicitly copies only public pages and assets into Nginx's document root. README, Dockerfile, and the Flutter repository are not served. Directory index pages work without an SPA fallback.

After deployment, check `/`, `/privacy/`, `/delete-account/`, `/robots.txt`, `/sitemap.xml`, and an asset such as `/assets/style.css`. Confirm `/README.md`, `/Dockerfile`, and `/missing-page` return 404. The two policy pages remain drafts until the launch decisions below are resolved.

## Local container check

From the repository root, with Docker running:

```sh
docker build -t suuuperxo-website ./website
docker run --rm -p 8080:80 suuuperxo-website
```

Open `http://localhost:8080/`. No Flutter build is involved.

## Launch decisions

- Configure DNS/HTTPS for the confirmed domain and route and test `suuuperXO@zg0ul.com`.
- Confirm the responsible operator/controller identity and contact details.
- Confirm authentication methods and the fields exposed in public rankings.
- Document actual data collection, AdMob and Firebase Analytics/Crashlytics configurations, consent, and applicable privacy disclosures; agree the final privacy policy with the owner.
- Implement and verify account deletion, identity verification, in-app deletion, deletion scope, retained data, backups, retention periods and response SLA; update the deletion page to reflect reality.
- Remove draft notices and `noindex` only after the policies and processes are approved and operational; add final legal pages to the sitemap.
- Confirm app store links and availability before adding download buttons. Provide reviewer credentials and mark app access as requiring login where online features require it.
