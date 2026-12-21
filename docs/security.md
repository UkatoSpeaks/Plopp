# Security and abuse

Free, anonymous, instant hosting attracts phishing kits, malware droppers and spam.
Phase 3 must be complete before public launch.

## Threats
| Threat | Example |
|---|---|
| Phishing | Fake bank / PayPal / Microsoft / SBI login page collecting credentials |
| Malware | Page linking to or auto-downloading malicious binaries |
| Spam / SEO | Thousands of throwaway pages with affiliate or scam links |
| Cookie theft | User page script reading app session cookies |
| Domain reputation | One bad page gets the whole domain blocklisted |

## Countermeasures
| Countermeasure | Feature |
|---|---|
| Separate SITES_DOMAIN; strict headers (CSP sandboxing as needed, `X-Content-Type-Options: nosniff`, `Referrer-Policy`, no app cookies reachable) | SV-06 |
| Turnstile on anonymous uploads and sign-up | AB-01 |
| Heuristic flag: password inputs + brand keywords → `pending_review`, not served | AB-02 |
| Outbound links checked against Safe Browsing / Web Risk; malicious → reject | AB-03 |
| Rate limits per IP and per account | AB-04 |
| "Report this page" link in the badge → `abuse_reports` | AB-05 |
| Admin queue with one-click block (Postgres + KV) | AB-06 |

## Notes
- Blocking must write Postgres then KV so serve stops within seconds.
- Hash reporter IPs; don't store raw IPs.
- Password cookies (PW-02) are signed with KV_SIGNING_SECRET and scoped to one site host.
- Consider submitting SITES_DOMAIN to the Public Suffix List so browsers isolate each subdomain.
