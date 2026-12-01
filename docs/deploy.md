# Deploying

Cloudflare Workers Builds deploys pushes to `natedunn/onda`:
`scripts/cloudflare-deploy.sh` for `main` and `staging`, and
`scripts/preview-build.sh` then `wrangler preview` for feature branches.
See [release.md](release.md) for the release and staging workflow.

| Branch | Convex | Worker | URL |
|---|---|---|---|
| `main` | prod, `laudable-gecko-621` | `onda` (`wrangler deploy`) | `https://onda.club` |
| `staging` | staging, `nate-dunn:onda:staging` | `onda-staging` (`CLOUDFLARE_ENV=staging`) | `https://staging.onda.club` |
| anything else | preview named after the branch | `wrangler preview --name <branch>` | `https://<branch>.preview.onda.club` |

The branch name becomes one DNS label: lowercased, anything outside
`[a-z0-9-]` turned into `-`, cut to 40 characters (`feat/Lists` →
`feat-lists`).

## Why it's this small

- **Config is baked in at build.** `apps/web` only reads `VITE_CONVEX_URL`,
  `VITE_CONVEX_SITE_URL`, and `VITE_SITE_URL` (exported by the deploy scripts
  and `scripts/build-web.sh`), so the Worker has no runtime vars and `previews`
  in `apps/web/wrangler.jsonc` is empty.
- **The gateway needs no registration.** A deployment signs its own address
  into the OAuth `state`; the dev gateway accepts any `*.convex.site`. New
  previews sign in through `gateway-dev.onda.club` with no setup.
- **Convex previews start from defaults.** Every new preview copies the
  project's preview defaults (`npx convex env default list --type preview`):
  dev OAuth apps, the dev gateway secret and callbacks, `AUTH_DEV_GUEST`,
  TMDB, IGDB. The script then sets `SITE_URL` using the preview deploy key.
- **Cleanup is automatic.** Convex deletes previews after 5 days (Free) / 14
  (Pro) without a deploy; Cloudflare deletes the oldest Worker Previews past
  100 (Free) / 500 (Paid).

## Workers Builds settings

### Production & Previews (`onda`)

Workers & Pages → `onda` → Settings → Builds:

- Git repository: `natedunn/onda`, production branch `main`
- Build command: *(empty)*
- Deploy command: `sh scripts/cloudflare-deploy.sh`
- Preview command:
  `sh scripts/preview-build.sh && cd apps/web && npx wrangler preview --config dist/server/wrangler.json --name "$(sh ../../scripts/preview-name.sh)"`
- Enable Preview builds: **on** (Worker Previews).
- Build secret `CONVEX_DEPLOY_KEY`:
  - Production: prod deploy key (`laudable-gecko-621`, `deployment:deploy` only)
  - Previews Base: preview deploy key (`deployment:deploy`, `deployment:env:view`, `deployment:env:write`)

### Staging (`onda-staging`)

Workers & Pages → `onda-staging` → Settings → Builds:

- Git repository: `natedunn/onda`, production branch `staging`
- Build command: *(empty)*
- Deploy command: `sh scripts/cloudflare-deploy.sh`
- Enable Preview builds: **off** (`onda` already handles feature-branch previews)
- Build secret `CONVEX_DEPLOY_KEY`: staging deploy key (`nate-dunn:onda:staging`)

## Changing settings

Run Convex CLI commands from `packages/backend` (or pass `--deployment`):

- **Prod Convex env:** `npx convex env set --deployment laudable-gecko-621 NAME value`
- **Staging Convex env:** `npx convex env set --deployment nate-dunn:onda:staging NAME value`
- **Preview defaults:** `CONVEX_DEPLOYMENT=dev:grandiose-yak-969 npx convex env default set --type preview NAME value`
- **New `VITE_*` value:** export it in `scripts/cloudflare-deploy.sh`,
  `scripts/preview-build.sh`, or `scripts/build-web.sh`.

## Deploying by hand

- `pnpm deploy:env` deploys `main` or `staging` (checks `CONVEX_DEPLOY_KEY` matches the branch).
- `pnpm deploy:preview` deploys a preview for the current feature branch.
- Gateways (`workers/gateway`), image proxy (`workers/images`), and music search
  mirror (`workers/music`) remain standalone Workers deployed independently from
  their folders under `workers/`.
