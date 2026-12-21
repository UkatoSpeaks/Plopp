# Decisions (ADR log)

Append new entries at the bottom. Format: number, title, date, status, context, decision, consequences.

## ADR-001 — Separate domain for user sites
- Date: 2026-12-21 · Status: accepted
- Context: User HTML is untrusted; phishing is the main abuse risk.
- Decision: Serve user content only on `{slug}.SITES_DOMAIN` (plopp.site), app on APP_DOMAIN (plopp.in).
- Consequences: App cookies are unreachable from user pages; blocklisting of the sites domain doesn't take down the app. Two Workers to deploy.

## ADR-002 — Postgres as truth, KV as serving mirror
- Date: 2026-12-21 · Status: accepted
- Context: Page views must be fast and cheap at the edge; dashboard needs relational queries.
- Decision: All writes go to Postgres first, then mirror to KV. `apps/serve` reads only KV + R2.
- Consequences: Every mutation must update both. KV is eventually consistent (~60s worst case globally); acceptable for deletes/blocks.

## ADR-003 — Neon over D1
- Date: 2026-12-21 · Status: accepted
- Context: Need Postgres features (Better Auth adapter, Drizzle, branching for previews).
- Decision: Neon serverless Postgres via HTTP driver.
- Consequences: Not on Cloudflare's network, so it must stay off the page-view hot path (see ADR-002).

## ADR-004 — R2 for files
- Date: 2026-12-21 · Status: accepted
- Context: Hosting is egress-heavy.
- Decision: Cloudflare R2 with zero egress fees; presigned URLs for direct browser uploads.
- Consequences: Cost scales with storage and operations, not traffic.

## ADR-005 — Public launch only after Phase 3
- Date: 2026-12-21 · Status: accepted
- Context: Anonymous hosting without abuse controls gets the domain blocklisted fast.
- Decision: No public launch until AB-01..AB-06 pass.
- Consequences: Phases 1–2 are private/beta only.
