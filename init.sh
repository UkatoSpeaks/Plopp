#!/usr/bin/env bash
# Plopp dev bootstrap: install, migrate, start web + serve, smoke-test.
set -euo pipefail
cd "$(dirname "$0")"

say()  { echo "==> $*"; }
warn() { echo "!!  $*"; }

# 1. Tooling
command -v node >/dev/null 2>&1 || { warn "Node.js not found. Install Node >= 20."; exit 1; }
NODE_MAJOR="$(node -p 'process.versions.node.split(".")[0]')"
[ "$NODE_MAJOR" -ge 20 ] || { warn "Node $NODE_MAJOR found, need >= 20."; exit 1; }
command -v pnpm >/dev/null 2>&1 || { warn "pnpm not found. Run: corepack enable && corepack prepare pnpm@latest --activate"; exit 1; }
say "Node $(node -v), pnpm $(pnpm -v)"

# 7. No app yet
if [ ! -f package.json ]; then
  echo "No app yet — implement feature S1 first"
  exit 0
fi

# 2. Install
say "Installing dependencies"
pnpm install

# 3. Env file
if [ ! -f .dev.vars ]; then
  cp .dev.vars.example .dev.vars
  warn "Created .dev.vars from .dev.vars.example — fill it in before using auth/DB/R2."
fi

var() { grep -E "^$1=" .dev.vars | head -1 | cut -d= -f2- || true; }

# 4. Migrate
if [ -n "$(var DATABASE_URL)" ]; then
  say "Running database migrations"
  pnpm db:migrate
else
  warn "DATABASE_URL is empty in .dev.vars — skipping migrations."
fi

# 5. Start both servers, kill both on exit
PIDS=()
cleanup() {
  say "Stopping dev servers"
  for p in "${PIDS[@]}"; do kill "$p" 2>/dev/null || true; done
}
trap cleanup EXIT INT TERM

say "Starting web (5173) and serve (8787)"
pnpm dev & PIDS+=($!)
pnpm dev:serve & PIDS+=($!)

wait_for() {
  local url=$1 name=$2
  for _ in $(seq 1 60); do
    curl -s -o /dev/null "$url" && return 0
    sleep 1
  done
  warn "$name did not come up at $url within 60s"
  return 1
}

# 6. Smoke tests
FAIL=0
wait_for http://localhost:5173 web || FAIL=1
wait_for http://localhost:8787 serve || FAIL=1

SITES_DOMAIN="$(var SITES_DOMAIN)"; SITES_DOMAIN="${SITES_DOMAIN:-plopp.site}"

code=$(curl -s -o /dev/null -w '%{http_code}' http://localhost:5173/ || true)
if [ "$code" = "200" ]; then echo "PASS web homepage (200)"; else echo "FAIL web homepage (got $code, want 200)"; FAIL=1; fi

code=$(curl -s -o /dev/null -w '%{http_code}' -H "Host: no-such-slug-000.$SITES_DOMAIN" http://localhost:8787/ || true)
if [ "$code" = "404" ]; then echo "PASS serve unknown slug (404)"; else echo "FAIL serve unknown slug (got $code, want 404)"; FAIL=1; fi

[ "$FAIL" = "0" ] && say "All smoke tests passed. Ctrl+C to stop." || warn "Smoke tests failed — fix before changing anything."

wait
