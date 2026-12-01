#!/usr/bin/env sh
# Workers Builds preview command, before `npx wrangler preview` (Cloudflare
# requires the command itself to call it). See docs/deploy.md.
#
# Deploys a Convex preview named after the branch and builds the app against
# it. A new preview starts with the project's preview defaults (`npx convex
# env default list --type preview`); only the app's origin differs per branch.
set -eu
cd "$(dirname "$0")/.."

name="$(sh scripts/preview-name.sh)"
# main and staging deploy with scripts/cloudflare-deploy.sh instead.
case "$name" in
"" | main | staging)
	echo "preview-build: no preview for '$name'" >&2
	exit 1
	;;
esac

: "${CONVEX_DEPLOY_KEY:?CONVEX_DEPLOY_KEY (the preview deploy key) is not set}"
# With any other key, `convex deploy` ignores --preview-name and deploys to
# that key's deployment, which would put this branch on production.
case "$CONVEX_DEPLOY_KEY" in
preview:*) ;;
*)
	echo "preview-build: CONVEX_DEPLOY_KEY is not a preview deploy key; refusing to deploy" >&2
	exit 1
	;;
esac

site="https://$name.preview.onda.club"
export VITE_SITE_URL="$site"

cd packages/backend
npx convex deploy --preview-name "$name" \
	--cmd "sh ../../scripts/build-web.sh" --cmd-url-env-var-name VITE_CONVEX_URL
npx convex env --preview-name "$name" set SITE_URL "$site"
echo "Preview: $site"
