# Data model

Postgres (Neon) is the source of truth. KV is a read-optimised mirror for `apps/serve`.
Better Auth also owns its own `session`, `account`, `verification` tables.

## Postgres tables
**users** — id (text pk), email (unique), name, image, plan (`free`|`pro`), is_admin (bool),
created_at, updated_at

**sites** — id (uuid pk), slug (unique), owner_id (fk users, nullable for anonymous),
claim_token (nullable, for DB-02), name, kind (`html`|`zip`|`pdf`|`jsx`), current_version (int),
status (`active`|`pending_review`|`blocked`|`expired`|`deleted`), password_hash (nullable),
expires_at (nullable), created_at, updated_at

**site_versions** — id (uuid pk), site_id (fk sites), version (int), r2_prefix,
file_count, total_bytes, created_at; unique (site_id, version)

**abuse_reports** — id (uuid pk), site_id (fk sites), reason, details, reporter_ip_hash,
status (`open`|`dismissed`|`actioned`), created_at, resolved_at, resolved_by (fk users)

**subscriptions** — id (uuid pk), user_id (fk users), provider (`razorpay`|`dodo`),
provider_sub_id (unique), plan, currency (`INR`|`USD`), status, current_period_end,
cancel_at_period_end (bool), created_at, updated_at

**custom_domains** — id (uuid pk), site_id (fk sites), hostname (unique), cf_hostname_id,
status (`pending`|`active`|`failed`), created_at

**api_keys** — id (uuid pk), user_id (fk users), name, key_hash (unique), prefix,
last_used_at, created_at, revoked_at

## KV
Key: `site:{slug}` (helpers in `packages/shared`)
```json
{
  "siteId": "uuid",
  "version": 3,
  "expiresAt": "2027-01-01T00:00:00Z",
  "status": "active",
  "passwordHash": null,
  "plan": "free"
}
```
Custom domains: `host:{hostname}` → `{ "slug": "brave-otter-42" }`.

## R2 layout
Bucket `plopp-sites`:
```
sites/{siteId}/v{version}/index.html
sites/{siteId}/v{version}/assets/...
```
Old versions stay until the site is deleted (VR-02 restores by pointing KV at an older version).
