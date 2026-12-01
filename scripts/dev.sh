#!/usr/bin/env sh
# `pnpm dev`: this checkout's own local Convex backend, plus the web app through
# Portless at https://onda.localhost:1355 (main checkout) or
# https://<worktree>.onda.localhost:1355 (any other worktree). Each checkout
# has its own URL, ports and data (packages/backend/.convex), so several can
# run at once. See docs/local-dev.md.
set -eu

root="$(git rev-parse --show-toplevel)"
main="$(git worktree list --porcelain | head -1 | cut -d' ' -f2-)"
cd "$root"

if [ "$root" = "$main" ]; then
	name=onda
	cloud=3210
else
	label="$(basename "$root" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9-]/-/g; s/--*/-/g; s/^-//; s/-$//; s/^onda-//')"
	name="$label.onda"
	# Stable per worktree, in a band clear of Portless (4000-4999) and the
	# OS's ephemeral ports.
	cloud=$((20000 + $(printf '%s' "$root" | cksum | cut -d' ' -f1) % 6000 * 2))
fi
site=$((cloud + 1))

export PORTLESS_PORT="${PORTLESS_PORT:-1355}"
url="https://$name.localhost:$PORTLESS_PORT"
backend="$root/packages/backend"
storage="$backend/.convex/local/default/"

[ -d node_modules ] || pnpm install --frozen-lockfile

# Give .env.local its final values up front. Convex would otherwise write them
# once its backend is up, which restarts Vite, and the Cloudflare plugin can
# crash on that restart.
write_env() {
	file=$1
	shift
	touch "$file"
	keys="$(for kv in "$@"; do printf '%s|' "${kv%%=*}"; done)"
	grep -vE "^(${keys%|})=" "$file" > "$file.tmp" || true
	for kv in "$@"; do printf '%s\n' "$kv" >> "$file.tmp"; done
	if cmp -s "$file.tmp" "$file"; then rm "$file.tmp"; else mv "$file.tmp" "$file"; fi
}
write_env "$backend/.env.local" "CONVEX_DEPLOYMENT=anonymous:anonymous-agent"
write_env "$root/apps/web/.env.local" \
	"VITE_CONVEX_URL=http://127.0.0.1:$cloud" \
	"VITE_CONVEX_SITE_URL=http://127.0.0.1:$site"

# This checkout's backends, found by the data folder in their command line.
backend_pids() { pgrep -f "convex-local-backend .*--local-storage $storage" || true; }

# A backend whose parent is gone (pid 1) was left behind by a run that crashed:
# stop it. One with a live parent is another `pnpm dev` of this checkout.
for pid in $(backend_pids); do
	if [ "$(ps -o ppid= -p "$pid" | tr -d ' ')" != 1 ]; then
		echo "dev: this checkout is already running (Convex backend pid $pid). Stop that pnpm dev first." >&2
		exit 1
	fi
	kill "$pid"
	echo "dev: stopped a Convex backend left over from an earlier run (pid $pid)"
done
i=0
while [ -n "$(backend_pids)" ] && [ "$i" -lt 20 ]; do i=$((i + 1)); sleep 0.5; done

export CONVEX_AGENT_MODE=anonymous
(cd "$backend" && npx convex dev --local-cloud-port "$cloud" --local-site-port "$site") &
convex_pid=$!
# Stop the backend too: if `convex dev` dies first, its backend outlives it.
trap 'kill "$convex_pid" 2>/dev/null || true; for pid in $(backend_pids); do kill "$pid" 2>/dev/null || true; done' EXIT
trap 'exit 130' INT TERM

# Settings first, then the app.
sh "$root/scripts/dev-seed.sh" "$cloud" "$url"

VITE_SITE_URL="$url" portless "$name" --force pnpm --filter @onda/web dev
