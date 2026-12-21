# Architecture

## Two domains
| Domain | Worker | Serves |
|---|---|---|
| APP_DOMAIN (plopp.in) | `apps/web` (SvelteKit) | landing, upload UI, auth, dashboard, API |
| `{slug}.SITES_DOMAIN` (plopp.site) | `apps/serve` | user-uploaded content only |

User content never runs on APP_DOMAIN. A phishing page on plopp.site cannot read plopp.in
cookies, and a blocklist hit on plopp.site does not take the app down.

## Diagram
```
 Browser ──paste/drop──▶ apps/web (plopp.in)
    │                      │ 1. POST /api/uploads  (Zod, Turnstile, limits.ts)
    │◀── presigned URL ────┤
    │                      │
    └── PUT files ───────▶ R2  sites/{siteId}/v{n}/...
    │                      │
    └── POST /finalize ──▶ apps/web
                           │ 2. Postgres: sites, site_versions   (source of truth)
                           │ 3. KV: slug -> {siteId, version, ...} (mirror)
                           ▼
                        link: https://{slug}.plopp.site

 Visitor ──▶ apps/serve (*.plopp.site)
               │ KV get slug ──▶ miss: 404 page
               │ status/expiry/password checks ──▶ removed / expired / password page
               │ R2 get sites/{siteId}/v{version}/{path}
               │ set Content-Type + security headers, inject badge (free plan)
               │ Analytics Engine writeDataPoint (non-blocking)
               ▼
             response            (no Postgres, ever)
```

## Upload flow
1. Client validates size against `limits.ts`, unzips with fflate if needed, checks for `index.html`.
2. `POST /api/uploads` creates a pending site and returns presigned R2 PUT URLs (UP-07).
3. Browser uploads files straight to R2.
4. `POST /api/uploads/finalize` verifies objects exist, runs abuse checks (AB-02, AB-03),
   writes Postgres, then mirrors to KV.

## Serving flow
KV lookup by slug → status/expiry/password gate → R2 fetch → headers + badge → Analytics Engine.
See `docs/security.md` for header details (SV-06).

## Write rule
Every create/update/delete/block: Postgres first, then KV. If the KV write fails, retry;
Postgres stays authoritative and a repair job can re-sync KV from it.
