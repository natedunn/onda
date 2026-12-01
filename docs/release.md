# Releasing Onda

Onda develops web (`apps/web`), backend (`packages/backend`), and iOS
(`apps/apple`) together from one monorepo with a single version number
(`package.json`).

## Branches

- **Feature branches** start from `staging` and open PRs into `staging`, never
  `main`. Each PR adds one file to `changes/` (see `changes/README.md`), or
  carries the `skip-changelog` label.
- **`staging`** deploys continuously to `https://staging.onda.club` and the
  `nate-dunn:onda:staging` Convex deployment.
- **`main`** only receives releases (`pnpm release <semver>`) and hotfixes
  (`--hotfix`). Pushing to `main` deploys production (`https://onda.club` +
  `laudable-gecko-621`), tags `v<version>`, publishes a GitHub Release, and
  brings `staging` up to `main` (`.github/workflows/release.yml`).

## Cutting a release

1. Check out `origin/staging` (or a clean branch at `origin/staging`) and run:
   ```sh
   pnpm release 0.2.0 --push
   ```
   This folds `changes/*.md` into `CHANGELOG.md`, bumps `package.json`, commits
   `Release 0.2.0`, pushes to `staging`, and opens the `staging → main` PR.
2. Refresh staging data (while production is single-user):
   ```sh
   pnpm staging:refresh
   ```
3. Verify on `https://staging.onda.club` and on your iPhone (`pnpm apple:phone`,
   switching Backend → Staging on the sign-in screen).
4. Merge the `staging → main` PR using a **merge commit** (never squash).
   Workers Builds deploys `onda.club`, and `.github/workflows/release.yml` tags
   `v0.2.0`, publishes the GitHub release, and syncs `staging`.
5. Once production is live, upload the TestFlight build from `main`:
   ```sh
   git fetch origin main && git switch --detach origin/main
   pnpm apple:testflight
   ```

### Pre-launch vs. post-launch

Before App Store launch, "cutting a release" ships production web + backend on
`onda.club` and a matching **TestFlight** build talking to production data.
Once Onda launches on the App Store, App Store review stays a separate step
using an already-tested TestFlight build — never coupled to every `pnpm release`.

## Hotfixes

Branch off `main`, fix the issue, add a `changes/*.md` file, run
`pnpm release <patch> --hotfix --push`, and merge into `main`. `release.yml`
merges `main` back into `staging` (or opens a PR if there is a conflict).

## Installed app builds (API compatibility)

Web updates immediately on deploy; installed iOS builds lag behind, so
production serves multiple iOS builds at once:

- **Expand-only backend API:** New queries/mutations, optional args, and new
  return fields are safe. Never rename/remove functions or add required args
  while older TestFlight/App Store builds call them. Use widen → migrate →
  narrow across releases.
- **Minimum build gate:** `MINIMUM_ONDA_IOS_BUILD` on a Convex deployment
  (`packages/backend/convex/app.ts`) blocks older iOS builds with an "Update
  Onda" screen. Leave unset unless a breaking release requires it:
  ```sh
  npx convex env set --deployment laudable-gecko-621 MINIMUM_ONDA_IOS_BUILD 261201.1430
  ```
- **Debug screen:** Debug builds always show Profile → Developer → Debug.
  Release/TestFlight builds show it only to user IDs listed in
  `DEVELOPER_USER_IDS` (comma-separated).

## One-time staging setup

Run these once to create the staging environment:

1. **Convex staging deployment:**
   ```sh
   npx convex deployment create nate-dunn:onda:staging --type prod
   ```
   Copy prod env vars to `nate-dunn:onda:staging` (setting `SITE_URL` to
   `https://staging.onda.club`), and add the new staging `*.convex.site` URL to
   `ALLOWED_TARGETS` in `workers/gateway/wrangler.jsonc` (`--env prod`) before
   redeploying the prod gateway.
2. **Staging Convex deploy key:**
   ```sh
   npx convex deployment token create workers-builds-staging --deployment nate-dunn:onda:staging
   ```
3. **Cloudflare Worker (`onda-staging`):**
   - Deploy once from `staging` with `WORKERS_CI_BRANCH=staging` and the staging
     `CONVEX_DEPLOY_KEY` (`pnpm deploy:env`) to create `onda-staging` on
     `staging.onda.club`.
   - Add a Workers Builds trigger for `onda-staging` watching branch `staging`,
     deploy command `sh scripts/cloudflare-deploy.sh`, with the staging
     `CONVEX_DEPLOY_KEY` secret.
   - Update the existing `onda` Worker's Cloudflare Workers Builds settings if
     needed so deploy command is `sh scripts/cloudflare-deploy.sh` and preview
     command is `sh scripts/preview-build.sh && cd apps/web && npx wrangler preview --config dist/server/wrangler.json --name "$(sh ../../scripts/preview-name.sh)"`.
4. **Update `apps/apple/Config/Shared.xcconfig`:** Set `ONDA_STAGING_URL` to the
   staging deployment's `https:/$()/<deployment>.convex.cloud` URL.
5. **Save preview key for `pnpm apple:phone`:** Save a Convex preview deploy
   key at `~/.config/onda/convex-preview-deploy-key` (`chmod 600`).
6. **GitHub repo settings:** Keep "Automatically delete head branches" **off**
   so merging `staging → main` never deletes `staging`.
