#!/usr/bin/env sh
# pnpm staging:refresh: replace staging's data with a copy of production's,
# so staging is tested on real data. Run it from your machine (uses your
# Convex login). See docs/release.md.
#
# Only while you are production's one user: a copy would put other people's
# data somewhere less careful. The script refuses once there are more.
set -eu
cd "$(dirname "$0")/../packages/backend"

PRODUCTION=laudable-gecko-621
STAGING=nate-dunn:onda:staging

dir="$(mktemp -d)"
trap 'rm -rf "$dir"' EXIT
snapshot="$dir/production.zip"

npx convex export --deployment "$PRODUCTION" --include-file-storage --path "$snapshot"

users="$(unzip -p "$snapshot" users/documents.jsonl | grep -c . || true)"
if [ "$users" -gt 1 ]; then
	echo "staging-refresh: production has $users users; copying their data to staging isn't OK. Refusing." >&2
	exit 1
fi

npx convex import --deployment "$STAGING" --replace-all "$snapshot"
echo "Staging now has production's data: https://staging.onda.club"
