# AGENTS.md — Plopp

## What this is
Plopp: instant hosting for AI-made pages. Paste HTML (or drop .html/.zip/.pdf) and get a shareable link in seconds. "Plop your page online."

- Monorepo: pnpm workspaces, TypeScript everywhere
- `apps/web`: SvelteKit (Svelte 5 runes), adapter-cloudflare — landing, upload, auth, dashboard, API (APP_DOMAIN = plopp.in)
- `apps/serve`: Cloudflare Worker serving user sites on `{slug}.SITES_DOMAIN` (plopp.site)
- `packages/db`: Drizzle ORM + Neon serverless Postgres (source of truth)
- `packages/shared`: types, slug generator, KV key helpers, plan limits (`limits.ts`)
- Storage: R2 (`plopp-sites`, `sites/{siteId}/v{version}/...`), Workers KV (hot-path slug lookups), Analytics Engine
- UI: Tailwind v4, shadcn-svelte (Bits UI), Lucide, svelte-sonner, GSAP (plop animation only)
- Forms: Superforms + Zod. Auth: Better Auth (email + Google)
- Abuse: Turnstile, Safe Browsing / Web Risk. Payments (later): Razorpay (INR), Dodo (USD)
- Zip: fflate. JSX (later): esbuild-wasm. Tests: Vitest, Playwright

Core rule: a page view on SITES_DOMAIN = KV lookup + R2 fetch. Never Postgres.

## Start of every session (mandatory)
1. Run `pwd`, read `claude-progress.txt` and `git log --oneline -20`.
2. Read `feature_list.json`; pick the highest-priority feature with `"passes": false`
   (lowest phase first, then file order). Work on ONE feature at a time.
3. Run `./init.sh` and smoke-test that the app boots before changing anything.
   If something is already broken, fix that first.

## End of every session (mandatory)
- Commit work with a conventional commit message (`feat:`, `fix:`, `chore:`, `docs:`, `test:`).
- Append a dated entry to `claude-progress.txt` (Done / Broken / Next / Notes).
- Leave the repo in a clean, bootable state. No half-finished features on main.

## Commands
(Scripts are created by feature S1.)
- `./init.sh` — install + migrate + start everything
- `pnpm dev` — SvelteKit app (apps/web, port 5173)
- `pnpm dev:serve` — wrangler dev for apps/serve (port 8787)
- `pnpm db:generate` / `pnpm db:migrate` / `pnpm db:studio` — Drizzle
- `pnpm test` — Vitest; `pnpm test:e2e` — Playwright
- `pnpm lint`, `pnpm check` (svelte-check + tsc), `pnpm format`
- `pnpm build`, `pnpm deploy:web`, `pnpm deploy:serve`

## Folder layout
```
apps/
  web/                 SvelteKit app (APP_DOMAIN)
    src/routes/        pages + API routes (+server.ts)
    src/lib/components/  UI (shadcn-svelte in components/ui)
    src/lib/server/    auth, db access, R2 presign, KV mirror
  serve/               Worker for *.SITES_DOMAIN
    src/index.ts       KV lookup -> R2 fetch -> headers/badge -> analytics
    src/pages/         404, expired, removed, password pages
packages/
  db/                  Drizzle schema, migrations, Neon client
  shared/              types, slug, KV keys, limits.ts
docs/                  architecture, data model, security, decisions
e2e/                   Playwright tests
```

## Rules
- `feature_list.json`: you may ONLY change a feature's `"passes"` from false to true, and only
  after verifying it end-to-end (Playwright test or documented manual browser check).
  Never delete, reorder, reword or merge entries. Append new features only if the user asks.
- `apps/serve` never imports `packages/db` or talks to Postgres.
- Postgres is written first, KV second. Any code that changes a site must update both.
- User-uploaded content is only ever served from SITES_DOMAIN, never APP_DOMAIN.
- Plan limits (file size, expiry, sites per account) live only in `packages/shared/limits.ts`.
  Never hardcode them elsewhere.
- Never commit secrets. Secrets live in `.dev.vars` (gitignored); keep `.dev.vars.example`
  updated with every new variable name.
- Svelte 5 runes only (`$state`, `$derived`, `$props`). No legacy `export let`.
- Use shadcn-svelte components before writing custom ones. No generic "AI slop" design:
  no purple gradients, no emoji-heavy UI, no stock hero layouts.
- Every API route validates input with Zod.
- Don't add a new dependency without saying why in the commit message.
- Run `pnpm check && pnpm test` before every commit.

## Docs
- [docs/architecture.md](docs/architecture.md) — domains, web vs serve, upload + serving flows
- [docs/data-model.md](docs/data-model.md) — Postgres tables, KV value shape, R2 key layout
- [docs/security.md](docs/security.md) — abuse threats and countermeasures by feature id
- [docs/decisions.md](docs/decisions.md) — ADR log
